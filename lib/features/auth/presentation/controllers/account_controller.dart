import 'package:get/get.dart';

import '../../../../core/errors/app_failure.dart';
import '../../domain/entities/auth_session.dart';
import '../../domain/repositories/auth_repository.dart';
import 'auth_controller.dart';

/// Profile, password, activation and password recovery. Each action validates its input locally first, so a bad
/// value never reaches the network.
class AccountController extends GetxController {
  AccountController({AuthRepository? repository, AuthController? auth})
    : _injectedRepository = repository,
      _injectedAuth = auth;

  static const int minPasswordLength = 8;

  /// The gateway accepts 8 to 64 characters.
  static const int maxPasswordLength = 64;

  final AuthRepository? _injectedRepository;
  final AuthController? _injectedAuth;

  AuthRepository get _repository =>
      _injectedRepository ?? Get.find<AuthRepository>();
  AuthController get _auth => _injectedAuth ?? Get.find<AuthController>();

  final busy = false.obs;
  final failure = Rxn<AppFailure>();

  /// Set after a successful save, so the screen can show a confirmation.
  final lastSuccess = RxnString();

  UserProfile? get profile => _auth.current?.profile;

  Future<bool> updateProfile({
    required String firstName,
    required String lastName,
    String? phone,
  }) {
    final error = _validateName(firstName, lastName) ?? _validatePhone(phone);
    if (error != null) {
      return _reject(error);
    }
    return _runSession(
      () => _repository.updateProfile(
        ProfileInput(firstName: firstName, lastName: lastName, phone: phone),
      ),
      success: 'Profile saved.',
    );
  }

  Future<bool> completeProfile({
    required String firstName,
    required String lastName,
    String? phone,
  }) {
    final error = _validateName(firstName, lastName) ?? _validatePhone(phone);
    if (error != null) {
      return _reject(error);
    }
    return _runSession(
      () => _repository.completeProfile(
        ProfileInput(firstName: firstName, lastName: lastName, phone: phone),
      ),
      success: 'Profile completed.',
    );
  }

  Future<bool> activateAccount(String code) {
    if (!RegExp(r'^\d{6}$').hasMatch(code.trim())) {
      return _reject(_validation('Enter the 6-digit activation code.'));
    }
    return _runSession(
      () => _repository.activateAccount(code),
      success: 'Account activated.',
    );
  }

  Future<bool> resendActivationCode() {
    return _runVoid(
      () => _repository.resendActivationCode(),
      success: 'A new code was sent.',
    );
  }

  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
  }) {
    final error = _validatePassword(newPassword);
    if (error != null) {
      return _reject(error);
    }
    if (currentPassword.isEmpty) {
      return _reject(_validation('Enter your current password.'));
    }
    return _runVoid(
      () => _repository.changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
      ),
      success: 'Password changed.',
    );
  }

  Future<bool> requestPasswordReset(String loginValue) {
    if (loginValue.trim().isEmpty) {
      return _reject(_validation('Enter your e-mail or phone number.'));
    }
    return _runVoid(
      () => _repository.requestPasswordReset(loginValue),
      success: 'If the account exists, a code was sent.',
    );
  }

  Future<bool> resetPassword({
    required String loginValue,
    required String resetCode,
    required String newPassword,
  }) {
    final error = _validatePassword(newPassword);
    if (error != null) {
      return _reject(error);
    }
    if (!RegExp(r'^\d{6}$').hasMatch(resetCode.trim())) {
      return _reject(_validation('Enter the 6-digit code from the e-mail.'));
    }
    return _runVoid(
      () => _repository.resetPassword(
        loginValue: loginValue,
        resetCode: resetCode,
        newPassword: newPassword,
      ),
      success: 'Password reset. Sign in with the new password.',
    );
  }

  Future<bool> _runSession(
    Future<AuthSession> Function() action, {
    required String success,
  }) async {
    if (busy.value) {
      return false;
    }
    busy.value = true;
    failure.value = null;
    try {
      _auth.applySession(await action());
      lastSuccess.value = success;
      return true;
    } on AppFailure catch (error) {
      failure.value = error;
      return false;
    } finally {
      busy.value = false;
    }
  }

  Future<bool> _runVoid(
    Future<void> Function() action, {
    required String success,
  }) async {
    if (busy.value) {
      return false;
    }
    busy.value = true;
    failure.value = null;
    try {
      await action();
      lastSuccess.value = success;
      return true;
    } on AppFailure catch (error) {
      failure.value = error;
      return false;
    } finally {
      busy.value = false;
    }
  }

  Future<bool> _reject(AppFailure error) {
    failure.value = error;
    return Future.value(false);
  }

  static AppFailure _validation(String message) {
    return AppFailure(kind: FailureKind.validation, message: message);
  }

  static AppFailure? _validateName(String firstName, String lastName) {
    if (firstName.trim().isEmpty || lastName.trim().isEmpty) {
      return _validation('First name and last name are required.');
    }
    return null;
  }

  static AppFailure? _validatePhone(String? phone) {
    final value = phone?.trim() ?? '';
    if (value.isEmpty) {
      return null;
    }
    return RegExp(r'^\+?[0-9 ()-]{6,20}$').hasMatch(value)
        ? null
        : _validation('Enter a valid phone number.');
  }

  static AppFailure? _validatePassword(String password) {
    if (password.length < minPasswordLength ||
        password.length > maxPasswordLength) {
      return _validation(
        'The password must be $minPasswordLength to $maxPasswordLength characters.',
      );
    }
    return null;
  }
}
