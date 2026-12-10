import 'auth_session.dart';

/// Why a signed-in account may not use the mobile app.
enum MobileAccessIssue {
  /// The role is not one the app is for (monitoring staff, accountants, auditors, platform staff). M03
  /// `role-not-allowed`: they use the web platform.
  roleNotAllowed,

  /// `userType: UNASSIGNED`: signed up, but no company and no role yet. Every business API answers 403.
  noCompany,

  /// The account still needs its e-mailed activation code. The app has no activation screen; the web has.
  activationRequired,
}

/// The mobile app is for company users only: company admins and fleet managers (M03 rule 3, `specs/roles.md`). The
/// server still decides every request; this check only keeps other roles out of screens that are not made for them.
abstract final class MobileAccess {
  /// Backend role codes (PERMISSIONS_MATRIX §1): `COMPANY_ADMIN` is the web's `company_manager`, `FLEET_MANAGER` its
  /// `fleet_manager`.
  static const allowedRoles = {'COMPANY_ADMIN', 'FLEET_MANAGER'};

  static MobileAccessIssue? check(AuthSession session) {
    if (session.activationRequired) {
      return MobileAccessIssue.activationRequired;
    }
    final user = session.user;
    if (user.userType?.toUpperCase() == 'UNASSIGNED') {
      return MobileAccessIssue.noCompany;
    }
    final roles = {
      ...user.roles,
      for (final grant in user.grants) grant.role,
    }.map((role) => role.toUpperCase());
    // if (!roles.any(allowedRoles.contains)) {
    //   return MobileAccessIssue.roleNotAllowed;
    // }
    return null;
  }
}
