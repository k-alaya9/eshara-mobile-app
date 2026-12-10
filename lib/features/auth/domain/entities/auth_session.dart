import '../../../../core/security/access_policy.dart';

/// A role granted within a scope (`me/permissions` → `grants`).
class AccessGrant {
  const AccessGrant({
    required this.role,
    this.scopeType,
    this.companyId,
    this.permissions = const {},
  });

  final String role;
  final String? scopeType;
  final String? companyId;
  final Set<String> permissions;
}

/// The signed-in person as the server describes them. Role codes are kept as the backend sends them.
class AppUser {
  const AppUser({
    required this.id,
    this.companyId,
    this.userType,
    this.roles = const {},
    this.permissions = const {},
    this.grants = const [],
  });

  final String id;

  /// The tenant the user belongs to. Null for platform staff. The backend scopes every call to it.
  final String? companyId;
  final String? userType;
  final Set<String> roles;
  final Set<String> permissions;
  final List<AccessGrant> grants;

  AccessPolicy get access => AccessPolicy(permissions);
}

/// The personal details of the account. [editable] is false until the account is activated.
class UserProfile {
  const UserProfile({
    this.firstName,
    this.lastName,
    this.phone,
    this.completed = false,
    this.editable = true,
    this.email,
  });

  final String? firstName;
  final String? lastName;
  final String? phone;

  /// The sign-in e-mail (profile `info.email`, else the permissions answer). Read only on the phone.
  final String? email;

  /// The personal information has been filled in.
  final bool completed;

  /// The profile may be changed. False while the activation code has not been entered.
  final bool editable;

  String get fullName => [firstName, lastName].whereType<String>().join(' ');
}

/// The values a person types for their profile.
class ProfileInput {
  const ProfileInput({
    required this.firstName,
    required this.lastName,
    this.phone,
  });

  final String firstName;
  final String lastName;
  final String? phone;
}

/// A signed-in session: who the user is, and whether onboarding comes first.
class AuthSession {
  const AuthSession({
    required this.user,
    this.profile,
    this.activationRequired = false,
    this.profileIncomplete = false,
  });

  final AppUser user;
  final UserProfile? profile;

  /// The account must be activated with the e-mailed code before anything else.
  final bool activationRequired;

  /// The account is active but its personal information is not filled in yet.
  final bool profileIncomplete;

  bool get needsOnboarding => activationRequired || profileIncomplete;
}
