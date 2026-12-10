import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../../../core/connectivity/connectivity_service.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/state/view_status.dart';
import '../../auth/domain/entities/auth_session.dart';
import '../../auth/domain/repositories/auth_repository.dart';
import '../../auth/presentation/controllers/auth_controller.dart';
import '../../notifications/presentation/controllers/push_controller.dart';
import '../../shell/presentation/shell_page.dart';
import '../domain/account_rules.dart';
import '../domain/sessions.dart';

enum ProfileIssue { offline, notEditable, generic }

/// M23: the signed-in user's name, phone, e-mail, company and role. The name and the phone are changed with
/// `PUT /authentication/profiles`; the e-mail, company and role only by an administrator (M23 rule 1). The backend
/// has no photo field, so the photo is not offered.
class ProfileController extends GetxController {
  ProfileController({
    AuthRepository? repository,
    AuthController? auth,
    ConnectivityService? connectivity,
  }) : _injectedRepository = repository,
       _injectedAuth = auth,
       _injectedConnectivity = connectivity;

  final AuthRepository? _injectedRepository;
  final AuthController? _injectedAuth;
  final ConnectivityService? _injectedConnectivity;

  AuthRepository get _repository =>
      _injectedRepository ?? Get.find<AuthRepository>();
  AuthController get _auth => _injectedAuth ?? Get.find<AuthController>();
  ConnectivityService get _connectivity =>
      _injectedConnectivity ?? Get.find<ConnectivityService>();

  final status = ViewStatus.idle.obs;
  final editing = false.obs;
  final saving = false.obs;
  final name = TextEditingController();
  final phone = TextEditingController();
  final nameInvalid = false.obs;
  final phoneInvalid = false.obs;
  final issue = Rxn<ProfileIssue>();

  /// Set after a successful save, for the toast; the page clears it.
  final saved = false.obs;

  UserProfile? get profile => _auth.current?.profile;
  AppUser? get user => _auth.current?.user;
  RxBool get online => _connectivity.online;

  @override
  void onReady() {
    super.onReady();
    unawaited(reload());
  }

  @override
  void onClose() {
    name.dispose();
    phone.dispose();
    super.onClose();
  }

  /// Reads the profile again (an administrator may have changed it). The shown data stays when this fails.
  Future<void> reload() async {
    status.value = profile == null ? ViewStatus.loading : ViewStatus.refreshing;
    try {
      _auth.applySession(await _repository.reloadSession());
      status.value = ViewStatus.success;
    } on AppFailure {
      status.value = profile == null ? ViewStatus.error : ViewStatus.success;
    }
  }

  void startEditing() {
    if (!online.value || profile?.editable == false) {
      issue.value = online.value
          ? ProfileIssue.notEditable
          : ProfileIssue.offline;
      return;
    }
    name.text = profile?.fullName ?? '';
    phone.text = formatLocalPhone(profile?.phone);
    nameInvalid.value = false;
    phoneInvalid.value = false;
    issue.value = null;
    editing.value = true;
  }

  void cancelEditing() {
    if (!saving.value) {
      editing.value = false;
      issue.value = null;
    }
  }

  Future<void> save() async {
    if (saving.value) {
      return;
    }
    final parts = splitName(name.text);
    final number = parsePhone(phone.text);
    nameInvalid.value = parts == null;
    phoneInvalid.value = number is InvalidPhone;
    if (parts == null || number is! ValidPhone) {
      return;
    }
    issue.value = null;
    if (!await _connectivity.refreshNow()) {
      issue.value = ProfileIssue.offline;
      return;
    }
    saving.value = true;
    try {
      final session = await _repository.updateProfile(
        ProfileInput(
          firstName: parts.first,
          lastName: parts.last,
          phone: number.e164,
        ),
      );
      _auth.applySession(session);
      editing.value = false;
      saved.value = true;
    } on AppFailure catch (error) {
      if (error.kind == FailureKind.validation &&
          error.fields.keys.any((k) => k.toLowerCase().contains('phone'))) {
        phoneInvalid.value = true;
      } else {
        issue.value = switch (error.kind) {
          FailureKind.network || FailureKind.timeout => ProfileIssue.offline,
          FailureKind.conflict => ProfileIssue.notEditable,
          _ => ProfileIssue.generic,
        };
      }
    } finally {
      saving.value = false;
    }
  }
}

/// [thisDeviceOnly]: the server did not give the list (403, a company account), so only this device is shown.
enum SessionsView { loading, data, thisDeviceOnly, error }

enum SessionIssue { offline, endNotAllowed, endFailed, everywhereFailed }

/// M26: the account's open sessions and «sign out of every device».
///
/// The list needs `SESSION_READ`, which the backend gives to the super admin only. A company account gets 403, and
/// then the list is just this device: the backend keeps one session per account (contract §3.2, a sign-in anywhere
/// replaces it), so this device is the only session there can be. It is built on the phone, not read from the server,
/// and the screen says the account opens one session at a time. «Sign out of every device» works either way
/// (`POST /auth/logout` ends every session of the account). The current session is never ended from the list: that is
/// signing out. Nothing is retried on its own.
class SessionsController extends GetxController {
  SessionsController({
    SessionRepository? repository,
    AuthController? auth,
    ConnectivityService? connectivity,
    Future<void> Function()? signOutEverywhere,
  }) : _injectedRepository = repository,
       _injectedAuth = auth,
       _injectedConnectivity = connectivity,
       _injectedSignOut = signOutEverywhere;

  final SessionRepository? _injectedRepository;
  final AuthController? _injectedAuth;
  final ConnectivityService? _injectedConnectivity;
  final Future<void> Function()? _injectedSignOut;

  SessionRepository get _repository =>
      _injectedRepository ?? Get.find<SessionRepository>();
  AuthController get _auth => _injectedAuth ?? Get.find<AuthController>();
  ConnectivityService get _connectivity =>
      _injectedConnectivity ?? Get.find<ConnectivityService>();

  /// Through the shell when it is open, so the cached data goes too.
  Future<void> Function() get _signOutEverywhere =>
      _injectedSignOut ??
      (Get.isRegistered<ShellController>()
          ? Get.find<ShellController>().signOutEverywhere
          : _auth.signOutEverywhere);

  final sessions = <AccountSession>[].obs;
  final view = SessionsView.loading.obs;
  final ending = RxnString();
  final signingOut = false.obs;
  final issue = Rxn<SessionIssue>();

  @override
  void onReady() {
    super.onReady();
    unawaited(load());
  }

  Future<void> load() async {
    final userId = _auth.current?.user.id;
    if (userId == null || userId.isEmpty) {
      view.value = SessionsView.error;
      return;
    }
    if (sessions.isEmpty) {
      view.value = SessionsView.loading;
    }
    try {
      sessions.assignAll(await _repository.ownSessions(userId));
      view.value = SessionsView.data;
    } on AppFailure catch (error) {
      if (error.kind == FailureKind.forbidden) {
        sessions.assignAll([
          AccountSession(
            sessionId: thisDeviceId,
            userId: userId,
            current: true,
            connected: true,
          ),
        ]);
        view.value = SessionsView.thisDeviceOnly;
      } else {
        view.value = SessionsView.error;
      }
    }
  }

  /// The id of the session row built on the phone when the server gives no list.
  static const thisDeviceId = 'this-device';

  /// Ends [session] (another device). Call it after the user confirmed.
  Future<void> end(AccountSession session) async {
    final userId = _auth.current?.user.id;
    if (session.current || ending.value != null || userId == null) {
      return;
    }
    issue.value = null;
    if (!await _connectivity.refreshNow()) {
      issue.value = SessionIssue.offline;
      return;
    }
    ending.value = session.sessionId;
    try {
      await _repository.endSession(
        userId: userId,
        sessionId: session.sessionId,
      );
      sessions.removeWhere((s) => s.sessionId == session.sessionId);
    } on AppFailure catch (error) {
      issue.value = switch (error.kind) {
        FailureKind.forbidden => SessionIssue.endNotAllowed,
        FailureKind.network || FailureKind.timeout => SessionIssue.offline,
        _ => SessionIssue.endFailed,
      };
    } finally {
      ending.value = null;
    }
  }

  /// Ends every session of the account, this one included; the app then returns to sign-in. Call it after the user
  /// confirmed. When the server does not confirm, nothing is cleared and the user is told.
  Future<void> signOutEverywhere() async {
    if (signingOut.value) {
      return;
    }
    issue.value = null;
    if (!await _connectivity.refreshNow()) {
      issue.value = SessionIssue.offline;
      return;
    }
    signingOut.value = true;
    try {
      await _signOutEverywhere();
    } on AppFailure catch (error) {
      issue.value =
          error.kind == FailureKind.network || error.kind == FailureKind.timeout
          ? SessionIssue.offline
          : SessionIssue.everywhereFailed;
    } finally {
      signingOut.value = false;
    }
  }
}

enum PasswordIssue {
  currentRequired,
  currentInvalid,
  rateLimited,
  weak,
  same,
  history,
  mismatch,
  offline,
  generic,
}

/// M26 (change password): the current password, the new one twice. `POST /auth/password/change` ends the other
/// sessions and answers new tokens, which the repository stores before anything else is sent. Nothing is retried.
class ChangePasswordController extends GetxController {
  ChangePasswordController({
    AuthRepository? repository,
    ConnectivityService? connectivity,
  }) : _injectedRepository = repository,
       _injectedConnectivity = connectivity;

  final AuthRepository? _injectedRepository;
  final ConnectivityService? _injectedConnectivity;

  AuthRepository get _repository =>
      _injectedRepository ?? Get.find<AuthRepository>();
  ConnectivityService get _connectivity =>
      _injectedConnectivity ?? Get.find<ConnectivityService>();

  final current = TextEditingController();
  final next = TextEditingController();
  final confirm = TextEditingController();
  final busy = false.obs;
  final done = false.obs;
  final currentIssue = Rxn<PasswordIssue>();
  final nextIssue = Rxn<PasswordIssue>();
  final confirmIssue = Rxn<PasswordIssue>();
  final formIssue = Rxn<PasswordIssue>();

  /// The rules met by what is typed now, for the live checklist.
  final check = PasswordCheck('').obs;

  @override
  void onInit() {
    super.onInit();
    next.addListener(_onNext);
  }

  void _onNext() => check.value = PasswordCheck(next.text);

  @override
  void onClose() {
    next.removeListener(_onNext);
    current.dispose();
    next.dispose();
    confirm.dispose();
    super.onClose();
  }

  Future<void> submit() async {
    if (busy.value) {
      return;
    }
    currentIssue.value = current.text.isEmpty
        ? PasswordIssue.currentRequired
        : null;
    final rules = PasswordCheck(next.text);
    nextIssue.value = !rules.valid
        ? PasswordIssue.weak
        : next.text == current.text
        ? PasswordIssue.same
        : null;
    confirmIssue.value = confirm.text != next.text
        ? PasswordIssue.mismatch
        : null;
    formIssue.value = null;
    if (currentIssue.value != null ||
        nextIssue.value != null ||
        confirmIssue.value != null) {
      return;
    }
    if (!await _connectivity.refreshNow()) {
      formIssue.value = PasswordIssue.offline;
      return;
    }
    busy.value = true;
    try {
      await _repository.changePassword(
        currentPassword: current.text,
        newPassword: next.text,
      );
      // The password change opened a new session, and the server ties the phone to its session.
      if (Get.isRegistered<PushController>()) {
        unawaited(Get.find<PushController>().refreshDevice());
      }
      current.clear();
      next.clear();
      confirm.clear();
      done.value = true;
    } on AppFailure catch (error) {
      final code = error.code?.toUpperCase();
      final fields = error.fields.entries
          .where((e) => e.key.toLowerCase().contains('password'))
          .map((e) => e.value.toLowerCase())
          .join(',');
      if (code == 'AUTH-017') {
        currentIssue.value = PasswordIssue.currentInvalid;
      } else if (code == 'AUTH-019' || error.kind == FailureKind.rateLimited) {
        currentIssue.value = PasswordIssue.rateLimited;
      } else if (code == 'AUTH-018') {
        nextIssue.value = PasswordIssue.same;
      } else if (error.kind == FailureKind.validation) {
        nextIssue.value = fields.contains('history')
            ? PasswordIssue.history
            : PasswordIssue.weak;
      } else {
        formIssue.value = switch (error.kind) {
          FailureKind.network || FailureKind.timeout => PasswordIssue.offline,
          _ => PasswordIssue.generic,
        };
      }
    } finally {
      current.clear();
      busy.value = false;
    }
  }
}
