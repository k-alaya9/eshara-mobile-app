/// Phone numbers are kept as E.164 (+963933507112) and shown the way people write them locally (0933 507 112), as on
/// the web (W58, `src/lib/phone.ts`). The server checks them again.
sealed class PhoneInput {
  const PhoneInput();
}

/// [e164] is null for an empty field: no phone.
final class ValidPhone extends PhoneInput {
  const ValidPhone(this.e164);

  final String? e164;
}

final class InvalidPhone extends PhoneInput {
  const InvalidPhone();
}

final _syriaMobileLocal = RegExp(r'^09\d{8}$');
final _syriaMobileE164 = RegExp(r'^\+9639(\d{8})$');
final _syriaLandlineE164 = RegExp(r'^\+963(1[1-9]|[2-5]\d)(\d{3})(\d{4})$');
final _e164 = RegExp(r'^\+\d{8,15}$');

/// `0933 507 112`, `+963 933 507 112` and `00963933507112` are all accepted.
PhoneInput parsePhone(String input) {
  final compact = input.replaceAll(RegExp(r'[\s\-().]'), '');
  if (compact.isEmpty) {
    return const ValidPhone(null);
  }
  final candidate = compact.startsWith('+')
      ? compact
      : compact.startsWith('00')
      ? '+${compact.substring(2)}'
      : _syriaMobileLocal.hasMatch(compact)
      ? '+963${compact.substring(1)}'
      : compact;
  return _e164.hasMatch(candidate)
      ? ValidPhone(candidate)
      : const InvalidPhone();
}

/// +963933507112 → «0933 507 112», +963112247788 → «011 224 7788»; other numbers as stored.
String formatLocalPhone(String? e164) {
  if (e164 == null || e164.isEmpty) {
    return '';
  }
  final landline = _syriaLandlineE164.firstMatch(e164);
  if (landline != null) {
    return '0${landline[1]} ${landline[2]} ${landline[3]}';
  }
  final mobile = _syriaMobileE164.firstMatch(e164);
  if (mobile == null) {
    return e164;
  }
  final digits = '09${mobile[1]}';
  return '${digits.substring(0, 4)} ${digits.substring(4, 7)} ${digits.substring(7)}';
}

/// The password rules of W04 / W59 (`src/lib/auth/password-policy.ts`): 12–128 characters, upper and lower case, a
/// digit and a symbol. Not one of the last five and not containing the name are judged by the server only.
class PasswordCheck {
  PasswordCheck(String password)
    : length = password.length >= 12 && password.length <= 128,
      mixedCase =
          RegExp('[a-z]').hasMatch(password) &&
          RegExp('[A-Z]').hasMatch(password),
      digit = RegExp(r'\d').hasMatch(password),
      symbol = RegExp('[^A-Za-z0-9]').hasMatch(password);

  final bool length;
  final bool mixedCase;
  final bool digit;
  final bool symbol;

  bool get valid => length && mixedCase && digit && symbol;
}

/// The profile name: 2–60 characters, split as the web does (first word, then the rest).
({String first, String last})? splitName(String input) {
  final name = input.trim().replaceAll(RegExp(r'\s+'), ' ');
  if (name.length < 2 || name.length > 60) {
    return null;
  }
  final space = name.indexOf(' ');
  return space < 0
      ? (first: name, last: '')
      : (first: name.substring(0, space), last: name.substring(space + 1));
}
