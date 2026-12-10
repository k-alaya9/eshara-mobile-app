import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

/// A push message, independent of Firebase.
class PushMessage {
  const PushMessage({this.title, this.body, this.data = const {}});

  final String? title;
  final String? body;

  /// Carries `type` and `id`, which say what the notification opens.
  final Map<String, Object?> data;
}

/// The phone's push channel.
abstract interface class PushMessaging {
  /// `ANDROID` or `IOS`, as the notification service names them.
  String get platform;

  Future<void> requestPermission();

  Future<bool> permissionGranted();

  /// This phone's token, or null while the platform cannot give one yet.
  Future<String?> token();

  Stream<String> get tokenRefreshes;

  /// Messages that arrive while the app is on screen. The system shows nothing for these.
  Stream<PushMessage> get foregroundMessages;

  /// Notifications tapped while the app was in the background.
  Stream<PushMessage> get openedMessages;

  /// The notification that launched the app, if one did.
  Future<PushMessage?> initialMessage();
}

class FirebasePushMessaging implements PushMessaging {
  /// Firebase is configured for Android and iOS only.
  static bool get isSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  FirebaseMessaging get _messaging => FirebaseMessaging.instance;

  @override
  String get platform =>
      defaultTargetPlatform == TargetPlatform.iOS ? 'IOS' : 'ANDROID';

  @override
  Future<void> requestPermission() async {
    await _messaging.requestPermission();
  }

  @override
  Future<bool> permissionGranted() async {
    final settings = await _messaging.getNotificationSettings();
    return settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional;
  }

  @override
  Future<String?> token() async {
    try {
      // The server sends through FCM's `messages:send` with a registration token. The newer `register()` gives an
      // installation ID for direct-send instead, which that API does not take.
      // ignore: deprecated_member_use
      return await _messaging.getToken();
    } on Object catch (error) {
      // No Google Play services, no network yet, or iOS still waiting for its APNs token.
      debugPrint('Push token unavailable: $error');
      return null;
    }
  }

  @override
  // ignore: deprecated_member_use
  Stream<String> get tokenRefreshes => _messaging.onTokenRefresh;

  @override
  Stream<PushMessage> get foregroundMessages =>
      FirebaseMessaging.onMessage.map(_read);

  @override
  Stream<PushMessage> get openedMessages =>
      FirebaseMessaging.onMessageOpenedApp.map(_read);

  @override
  Future<PushMessage?> initialMessage() async {
    final message = await _messaging.getInitialMessage();
    return message == null ? null : _read(message);
  }

  static PushMessage _read(RemoteMessage message) {
    final data = Map<String, Object?>.from(message.data);
    return PushMessage(
      title: message.notification?.title ?? data['title'] as String?,
      body: message.notification?.body ?? data['body'] as String?,
      data: data,
    );
  }
}
