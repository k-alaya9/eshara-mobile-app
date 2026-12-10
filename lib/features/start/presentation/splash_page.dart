import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../app/app_routes.dart';
import '../../../core/cache/cache_store.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/storage/app_preferences.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../auth/presentation/controllers/auth_controller.dart';
import 'splash_scene.dart';

/// What the splash shows while it decides where to go (M01).
enum SplashState { restoring, offline, maintenance, error }

/// M01: restores the stored session, then opens home, the sign-in screen or the welcome slides.
///
/// The session is restored while the logo animation plays, and the result is acted on once the animation has finished.
///
/// - No network with a saved session and cached data: offers to open the saved data.
/// - Maintenance (503 `GATEWAY-007`): the maintenance state.
/// - A session the server ended: the sign-in screen with the «signed out» sheet.
/// The «mandatory update» state needs a version endpoint the backend does not have, so it is not built.
class SplashController extends GetxController {
  SplashController({
    AuthController? auth,
    AppPreferences? preferences,
    CacheStore? cache,
  }) : _injectedAuth = auth,
       _injectedPreferences = preferences,
       _injectedCache = cache;

  final AuthController? _injectedAuth;
  final AppPreferences? _injectedPreferences;
  final CacheStore? _injectedCache;

  AuthController get _auth => _injectedAuth ?? Get.find<AuthController>();
  AppPreferences get _preferences =>
      _injectedPreferences ?? Get.find<AppPreferences>();
  CacheStore get _cache => _injectedCache ?? Get.find<CacheStore>();

  final state = SplashState.restoring.obs;
  final failure = Rxn<AppFailure>();

  /// A saved home exists for the last user, so the app can open offline.
  final canOpenSaved = false.obs;

  final _introDone = Completer<void>();

  /// Set by the page: the closing animation, played before leaving the splash.
  Future<void> Function()? playExit;

  /// The page calls this when the logo animation has finished.
  void introFinished() {
    if (!_introDone.isCompleted) _introDone.complete();
  }

  @override
  void onReady() {
    super.onReady();
    unawaited(start());
  }

  Future<void> start() async {
    state.value = SplashState.restoring;
    failure.value = null;
    await Future.wait<void>([_auth.restoreSession(), _introDone.future]);
    switch (_auth.status.value) {
      case AuthStatus.authenticated:
        await _leaveTo(AppRoutes.home);
      case AuthStatus.failed:
        _showFailure(_auth.failure.value);
      case AuthStatus.unauthenticated ||
          AuthStatus.unknown ||
          AuthStatus.restoring:
        final ended = _auth.endReason.value;
        if (ended != null || _preferences.welcomeSeen) {
          await _leaveTo(
            AppRoutes.login,
            arguments: {LoginArgs.sessionEnded: ?ended},
          );
        } else {
          await _leaveTo(AppRoutes.welcome);
        }
    }
  }

  Future<void> openSaved() => _leaveTo(AppRoutes.home);

  Future<void> _leaveTo(String route, {Object? arguments}) async {
    await playExit?.call();
    await Get.offAllNamed<void>(route, arguments: arguments);
  }

  void _showFailure(AppFailure? error) {
    failure.value = error;
    switch (error?.kind) {
      case FailureKind.network || FailureKind.timeout:
        final key = _preferences.lastHomeKey;
        canOpenSaved.value = key != null && _cache.read(key) != null;
        state.value = SplashState.offline;
      case FailureKind.maintenance || FailureKind.serviceUnavailable:
        state.value = SplashState.maintenance;
      default:
        state.value = SplashState.error;
    }
  }
}

class SplashBinding extends Bindings {
  @override
  void dependencies() => Get.lazyPut(SplashController.new);
}

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> with TickerProviderStateMixin {
  final SplashController controller = Get.find<SplashController>();

  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2800),
  );
  late final AnimationController _idle = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2000),
  );
  late final AnimationController _exit = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 620),
  );
  late final AnimationController _compact = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
  );
  late final Animation<double> _compactCurve = CurvedAnimation(
    parent: _compact,
    curve: Curves.easeInOutCubic,
  );

  /// The product name fades in at the end of the film and out when it closes.
  late final Animation<double> _namesFade = _intro.drive(
    CurveTween(curve: const Interval(.86, 1, curve: Curves.easeOut)),
  );

  StreamSubscription<SplashState>? _stateChanges;
  bool _started = false;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    controller.playExit = _playExit;
    _stateChanges = controller.state.listen((_) => _syncToState());
    _intro.addStatusListener((status) {
      if (status != AnimationStatus.completed) return;
      _syncToState();
      controller.introFinished();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    // The system's «remove animations» setting: show the finished logo at once.
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (_reduceMotion) {
      _intro.value = 1;
    } else {
      unawaited(_intro.forward());
    }
  }

  /// The signal loops only while the session is still being restored.
  void _syncToState() {
    if (!mounted) return;
    final restoring = controller.state.value == SplashState.restoring;
    if (restoring) {
      unawaited(_compact.reverse());
      if (_intro.isCompleted && !_reduceMotion && !_idle.isAnimating) {
        unawaited(_idle.repeat());
      }
    } else {
      _idle.stop();
      unawaited(_compact.forward());
    }
    setState(() {});
  }

  Future<void> _playExit() async {
    _idle.stop();
    if (_reduceMotion || !mounted) return;
    try {
      await _exit.forward(from: 0).orCancel;
    } on TickerCanceled {
      // The page went away first: nothing left to animate.
    }
  }

  @override
  void dispose() {
    controller.playExit = null;
    controller.introFinished();
    unawaited(_stateChanges?.cancel());
    _intro.dispose();
    _idle.dispose();
    _exit.dispose();
    _compact.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final padding = MediaQuery.paddingOf(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: SplashPalette.night,
        body: LayoutBuilder(
          builder: (context, constraints) {
            return Stack(
              children: [
                Positioned.fill(
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: SplashScene(
                        intro: _intro,
                        idle: _idle,
                        exit: _exit,
                        compact: _compactCurve,
                        padding: padding,
                        appBackground: AppColors.bg,
                      ),
                    ),
                  ),
                ),
                AnimatedBuilder(
                  animation: Listenable.merge([_compactCurve, _exit, _intro]),
                  builder: (context, _) {
                    final layout = SplashLayout.of(
                      constraints.biggest,
                      padding,
                      _compactCurve.value,
                    );
                    final fade =
                        _namesFade.value *
                        (1 - _exit.value * 3).clamp(0.0, 1.0);
                    return Positioned(
                      top: layout.namesTop,
                      left: AppSpacing.s6,
                      right: AppSpacing.s6,
                      height: SplashLayout.namesHeight,
                      child: Opacity(
                        opacity: fade,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                l10n.appName,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: AppTextSize.txl,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.s1),
                              Text(
                                l10n.appTagline,
                                style: const TextStyle(color: Colors.white70),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
                Obx(() {
                  final state = controller.state.value;
                  final canOpenSaved = controller.canOpenSaved.value;
                  final failure = controller.failure.value;
                  if (state == SplashState.restoring) {
                    return _Restoring(
                      label: l10n.restoringSession,
                      visible: _idle.isAnimating,
                    );
                  }
                  final compact = SplashLayout.of(
                    constraints.biggest,
                    padding,
                    1,
                  );
                  return Positioned(
                    top: compact.panelTop,
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: 1),
                      duration: const Duration(milliseconds: 420),
                      curve: Curves.easeOutCubic,
                      builder: (context, value, child) => Opacity(
                        opacity: value,
                        child: Transform.translate(
                          offset: Offset(0, (1 - value) * 24),
                          child: child,
                        ),
                      ),
                      child: SafeArea(
                        top: false,
                        child: SingleChildScrollView(
                          child: _message(l10n, state, failure, canOpenSaved),
                        ),
                      ),
                    ),
                  );
                }),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _message(
    AppLocalizations l10n,
    SplashState state,
    AppFailure? failure,
    bool canOpenSaved,
  ) {
    final retry = _LightButton(label: l10n.retry, onPressed: controller.start);
    return switch (state) {
      SplashState.offline => StateView(
        dark: true,
        icon: Icons.wifi_off_rounded,
        title: l10n.splashOfflineTitle,
        body: l10n.splashOfflineBody,
        actions: [
          retry,
          if (canOpenSaved)
            TextButton(
              onPressed: controller.openSaved,
              style: TextButton.styleFrom(foregroundColor: Colors.white),
              child: Text(l10n.splashOpenSaved),
            ),
        ],
      ),
      SplashState.maintenance => StateView(
        dark: true,
        icon: Icons.build_circle_outlined,
        title: l10n.splashMaintenanceTitle,
        body: l10n.splashMaintenanceBody,
        actions: [retry],
      ),
      _ => StateView(
        dark: true,
        icon: Icons.error_outline,
        title: l10n.splashErrorTitle,
        body: failure?.kind == FailureKind.configuration
            ? l10n.splashConfigError
            : l10n.loginErrorGeneric,
        actions: [retry],
      ),
    };
  }
}

/// Shown only when restoring the session outlasts the animation.
class _Restoring extends StatelessWidget {
  const _Restoring({required this.label, required this.visible});

  final String label;
  final bool visible;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: AppSpacing.s6,
      right: AppSpacing.s6,
      bottom: AppSpacing.s8,
      child: SafeArea(
        top: false,
        child: AnimatedOpacity(
          opacity: visible ? 1 : 0,
          duration: const Duration(milliseconds: 500),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white70),
          ),
        ),
      ),
    );
  }
}

class _LightButton extends StatelessWidget {
  const _LightButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: SplashPalette.night,
      ),
      child: Text(label),
    );
  }
}
