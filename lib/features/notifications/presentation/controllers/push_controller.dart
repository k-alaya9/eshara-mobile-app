import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../app/app_routes.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/connectivity/connectivity_service.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/localization/locale_controller.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../commands/domain/repositories/command_repository.dart';
import '../../data/push/push_messaging.dart';
import '../../data/push/push_payload.dart';
import '../../domain/entities/app_notification.dart';
import '../../domain/repositories/notification_repository.dart';

typedef PushNavigate = Future<void> Function(String route, String argument);
typedef PushBanner = void Function(PushMessage message, VoidCallback onTap);

/// Push notifications for the life of the app: keeps this phone registered with the notification service, shows
/// messages that arrive while the app is open, and opens the screen a tapped notification points at.
///
/// A failed registration never reaches the user: it is sent again when the network returns or the app next starts.
class PushController extends GetxController {
  PushController({
    PushMessaging? messaging,
    NotificationRepository? repository,
    AuthController? auth,
    LocaleController? locale,
    ConnectivityService? connectivity,
    CommandRepository? commands,
    PushNavigate? navigate,
    PushBanner? banner,
  }) : _messaging = messaging ?? Get.find<PushMessaging>(),
       _injectedRepository = repository,
       _auth = auth ?? Get.find<AuthController>(),
       _locale = locale ?? Get.find<LocaleController>(),
       _connectivity = connectivity ?? Get.find<ConnectivityService>(),
       _injectedCommands = commands,
       _navigate = navigate ?? _openRoute,
       _banner = banner ?? _showBanner;

  /// Signing out must not wait long for a phone that has no network.
  static const _removeTimeout = Duration(seconds: 3);

  final PushMessaging _messaging;
  final NotificationRepository? _injectedRepository;
  final AuthController _auth;
  final LocaleController _locale;
  final ConnectivityService _connectivity;
  final CommandRepository? _injectedCommands;
  final PushNavigate _navigate;
  final PushBanner _banner;

  NotificationRepository get _repository =>
      _injectedRepository ?? Get.find<NotificationRepository>();
  CommandRepository get _commands =>
      _injectedCommands ?? Get.find<CommandRepository>();

  final List<Worker> _workers = [];
  final List<StreamSubscription<Object?>> _subscriptions = [];

  String? _token;

  /// What the server last accepted, so the same registration is not sent twice.
  String? _registered;
  bool _syncing = false;
  bool _syncAgain = false;

  bool _homeOpen = false;
  NotificationRoute? _pending;

  @override
  void onInit() {
    super.onInit();
    _workers
      ..add(ever<AuthStatus>(_auth.status, _onAuthStatus))
      ..add(ever<Locale>(_locale.locale, (_) => unawaited(_sync())))
      ..add(
        ever<bool>(_connectivity.online, (online) {
          if (online) unawaited(_sync());
        }),
      );
    _subscriptions
      ..add(
        _messaging.tokenRefreshes.listen((token) {
          _token = token;
          unawaited(_sync());
        }),
      )
      ..add(_messaging.foregroundMessages.listen(_onForeground))
      ..add(_messaging.openedMessages.listen(_onOpened));
    unawaited(_readInitialMessage());
    _onAuthStatus(_auth.status.value);
  }

  @override
  void onClose() {
    for (final worker in _workers) {
      worker.dispose();
    }
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    super.onClose();
  }

  /// The signed-in shell is on screen: ask for permission, then open a notification that was tapped before it was.
  Future<void> homeOpened() async {
    _homeOpen = true;
    final pending = _pending;
    _pending = null;
    if (pending != null) await _open(pending);
    try {
      await _messaging.requestPermission();
    } on Object catch (error) {
      debugPrint('Push permission request failed: $error');
    }
  }

  /// The session changed under the same user (a new password): the server ties the device to the new session.
  Future<void> refreshDevice() {
    _registered = null;
    return _sync();
  }

  /// Called before the session ends, while the request can still be authorised. The server also removes the
  /// session's devices at sign-out, so a failure here changes nothing for the user.
  Future<void> removeDevice() async {
    _pending = null;
    final token = _token;
    if (token == null) return;
    try {
      await _repository.removeDevice(token).timeout(_removeTimeout);
    } on Object catch (error) {
      debugPrint('Push device not removed: $error');
    }
  }

  void _onAuthStatus(AuthStatus status) {
    if (status == AuthStatus.authenticated) {
      unawaited(_sync());
    } else if (status == AuthStatus.unauthenticated) {
      _registered = null;
      _homeOpen = false;
    }
  }

  Future<void> _sync() async {
    if (!_auth.isAuthenticated) return;
    if (_syncing) {
      _syncAgain = true;
      return;
    }
    _syncing = true;
    try {
      final token = _token ??= await _messaging.token();
      final userId = _auth.current?.user.id;
      final locale = _locale.locale.value.languageCode;
      if (token == null || !_auth.isAuthenticated) return;
      final registration = '$userId|$token|$locale';
      if (registration == _registered) return;
      await _repository.registerDevice(
        token: token,
        platform: _messaging.platform,
        appVersion: AppConfig.appVersion,
        locale: locale,
      );
      _registered = registration;
    } on AppFailure catch (error) {
      debugPrint('Push device not registered: ${error.kind}');
    } finally {
      _syncing = false;
      if (_syncAgain) {
        _syncAgain = false;
        unawaited(_sync());
      }
    }
  }

  Future<void> _readInitialMessage() async {
    try {
      final message = await _messaging.initialMessage();
      if (message != null) _onOpened(message);
    } on Object catch (error) {
      debugPrint('Push launch message unreadable: $error');
    }
  }

  void _onForeground(PushMessage message) {
    if (!_auth.isAuthenticated) return;
    if (message.title == null && message.body == null) return;
    _banner(message, () => _onOpened(message));
  }

  void _onOpened(PushMessage message) {
    final route = PushPayload.routeOf(message.data);
    if (route != null) unawaited(_open(route));
  }

  Future<void> _open(NotificationRoute route) async {
    if (!_homeOpen) {
      _pending = route;
      return;
    }
    final id = route.targetId;
    switch (route.type) {
      case NotificationTargetType.alert:
        await _navigate(AppRoutes.alertDetails, id);
      case NotificationTargetType.incident:
        await _navigate(AppRoutes.incident, id);
      case NotificationTargetType.vehicle:
        await _navigate(AppRoutes.theftActive, id);
      case NotificationTargetType.command:
        // The commands screen is per vehicle, and the notification names the command.
        try {
          final command = await _commands.getCommand(id);
          await _navigate(AppRoutes.commands, command.vehicleId);
        } on AppFailure catch (error) {
          debugPrint('Push command not opened: ${error.kind}');
        }
      case NotificationTargetType.unknown:
        break;
    }
  }

  static Future<void> _openRoute(String route, String argument) async {
    if (Get.currentRoute == route) {
      // The open page keeps its controller, so it is closed before the same screen opens on another item.
      Get.until((page) => page.settings.name == AppRoutes.home);
      await Future<void>.delayed(const Duration(milliseconds: 350));
    }
    unawaited(
      Get.toNamed<void>(route, arguments: argument, preventDuplicates: false),
    );
  }

  static void _showBanner(PushMessage message, VoidCallback onTap) {
    Get.rawSnackbar(
      title: message.title,
      message: message.body ?? '',
      snackPosition: SnackPosition.TOP,
      duration: const Duration(seconds: 5),
      margin: const EdgeInsets.all(AppSpacing.s3),
      borderRadius: AppRadius.r3xl,
      backgroundColor: AppColors.brand,
      icon: const Icon(Icons.notifications_active, color: Colors.white),
      onTap: (_) {
        unawaited(Get.closeCurrentSnackbar());
        onTap();
      },
    );
  }
}
