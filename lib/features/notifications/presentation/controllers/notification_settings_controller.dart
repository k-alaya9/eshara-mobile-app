import 'dart:async';

import 'package:get/get.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/state/view_status.dart';
import '../../data/push/push_messaging.dart';
import '../../domain/entities/notification_preferences.dart';
import '../../domain/repositories/notification_repository.dart';
import 'push_controller.dart';

/// The line shown under the settings after an action.
enum NotificationSettingsNotice {
  saveFailed,
  testSent,
  testDryRun,
  testNoDevice,
  testFailed,
}

/// M25: what the user is notified about, and a test notification to this user's phones.
class NotificationSettingsController extends GetxController {
  NotificationSettingsController({
    NotificationRepository? repository,
    PushMessaging? messaging,
  }) : _injectedRepository = repository,
       _injectedMessaging = messaging;

  final NotificationRepository? _injectedRepository;
  final PushMessaging? _injectedMessaging;

  NotificationRepository get _repository =>
      _injectedRepository ?? Get.find<NotificationRepository>();

  final status = ViewStatus.idle.obs;
  final preferences = Rxn<NotificationPreferences>();
  final saving = false.obs;
  final testing = false.obs;
  final notice = Rxn<NotificationSettingsNotice>();

  /// The phone's own setting blocks notifications, whatever is chosen here.
  final blockedByPhone = false.obs;

  @override
  void onInit() {
    super.onInit();
    unawaited(load());
  }

  Future<void> load() async {
    status.value = ViewStatus.loading;
    notice.value = null;
    unawaited(_readPhonePermission());
    try {
      preferences.value = await _repository.getPreferences();
      status.value = ViewStatus.success;
    } on AppFailure {
      status.value = ViewStatus.error;
    }
  }

  /// Shows the choice at once and puts it back when the server refuses it.
  Future<void> save(NotificationPreferences next) async {
    final previous = preferences.value;
    if (saving.value || previous == null) return;
    saving.value = true;
    notice.value = null;
    preferences.value = next;
    try {
      preferences.value = await _repository.savePreferences(next);
    } on AppFailure {
      preferences.value = previous;
      notice.value = NotificationSettingsNotice.saveFailed;
    } finally {
      saving.value = false;
    }
  }

  Future<void> sendTest() async {
    if (testing.value) return;
    testing.value = true;
    notice.value = null;
    try {
      final result = await _repository.sendTestNotification();
      notice.value = result.dryRun
          ? NotificationSettingsNotice.testDryRun
          : result.delivered > 0
          ? NotificationSettingsNotice.testSent
          : NotificationSettingsNotice.testFailed;
    } on AppFailure catch (error) {
      if (error.code == 'NOTIFICATION-002') {
        notice.value = NotificationSettingsNotice.testNoDevice;
        // The next test can succeed once this phone is registered again.
        if (Get.isRegistered<PushController>()) {
          unawaited(Get.find<PushController>().refreshDevice());
        }
      } else {
        notice.value = NotificationSettingsNotice.testFailed;
      }
    } finally {
      testing.value = false;
    }
  }

  Future<void> _readPhonePermission() async {
    final messaging =
        _injectedMessaging ??
        (Get.isRegistered<PushMessaging>() ? Get.find<PushMessaging>() : null);
    if (messaging == null) return;
    try {
      blockedByPhone.value = !await messaging.permissionGranted();
    } on Object {
      blockedByPhone.value = false;
    }
  }
}
