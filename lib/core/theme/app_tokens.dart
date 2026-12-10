// Generated from design/tokens/tokens.json (fleet-handoff). One change by hand: `IncidentStatusColors.new` is
// `newIncident`, because `new` is a reserved word in Dart.
import 'package:flutter/material.dart';

/// The colours of the app. The light set is the handoff's tokens; the dark set follows its «monitoring» tokens.
///
/// Screens read these while they build, so switching [dark] needs every widget built again: `ThemeController` sets
/// the flag and rebuilds the whole tree. Nothing here is a compile-time constant any more.
class AppColors {
  AppColors._();

  /// True while the dark palette is in use.
  static bool dark = false;

  static Color _pick(int light, int night) => Color(dark ? night : light);

  /// Brand surfaces: headers, top bars, the sign-in header. White text reads on it in both modes.
  static Color get brand => _pick(0xFF0B5C73, 0xFF10414F);

  /// The accent: buttons, links, selected states. White bold text reads on it in both modes.
  static Color get primary => _pick(0xFF0B5C73, 0xFF2A8FA8);
  static Color get primaryHover => _pick(0xFF08465A, 0xFF237A90);
  static Color get primaryTint => _pick(0xFFE3EFF2, 0xFF143A45);
  static Color get primarySoft => _pick(0xFFEEF6F8, 0xFF10262D);
  static Color get primaryDisabled => _pick(0xFF9DB9C2, 0xFF2A4A54);
  static Color get bg => _pick(0xFFF4F5F2, 0xFF0E1216);
  static Color get surface => _pick(0xFFFFFFFF, 0xFF151B21);
  static Color get surfaceSubtle => _pick(0xFFFAFAF8, 0xFF181F26);
  static Color get surfaceMuted => _pick(0xFFF0F1ED, 0xFF1C242C);
  static Color get border => _pick(0xFFE1E3DE, 0xFF27313A);
  static Color get borderStrong => _pick(0xFFC9CDC6, 0xFF33404B);
  static Color get divider => _pick(0xFFEEF0EC, 0xFF1F272F);
  static Color get text => _pick(0xFF16191D, 0xFFE7ECEF);
  static Color get textSecondary => _pick(0xFF3F464D, 0xFFC9D2D9);
  static Color get textMuted => _pick(0xFF5B636B, 0xFF93A0AB);
  static Color get textDisabled => _pick(0xFF8A9199, 0xFF5F6B75);
  static Color get overlay => _pick(0x7316191D, 0x99000000);
  static Color get dialogBackdrop => _pick(0xFF5E646A, 0xFF000000);
}

/// A status colour triple: solid (icons/markers), tint (chip background), ink (chip text). The light tint and ink are
/// the tokens; in the dark palette they are worked out from [solid]: the solid at 22 % over the dark card, and the
/// solid lightened, so every status keeps its hue and stays readable.
class StatusColor {
  const StatusColor(this.label, this.solid, this._tint, this._ink);
  final String label;
  final Color solid;
  final Color _tint;
  final Color _ink;

  Color get tint => AppColors.dark
      ? Color.alphaBlend(solid.withValues(alpha: .22), const Color(0xFF151B21))
      : _tint;

  Color get ink =>
      AppColors.dark ? Color.lerp(solid, const Color(0xFFFFFFFF), .45)! : _ink;
}

class VehicleStatusColors {
  VehicleStatusColors._();
  static const moving = StatusColor(
    'متحركة',
    Color(0xFF1F9D55),
    Color(0xFFE3F4EA),
    Color(0xFF177A42),
  );
  static const stopped = StatusColor(
    'متوقفة',
    Color(0xFF2F6FDB),
    Color(0xFFE5EDFB),
    Color(0xFF2459B8),
  );
  static const idle = StatusColor(
    'في وضع الخمول',
    Color(0xFFD98A00),
    Color(0xFFFBF0DC),
    Color(0xFF8A5400),
  );
  static const offline = StatusColor(
    'غير متصلة',
    Color(0xFF7A838C),
    Color(0xFFECEEEF),
    Color(0xFF5D656D),
  );
  static const alert = StatusColor(
    'إنذار',
    Color(0xFFD93636),
    Color(0xFFFBE5E5),
    Color(0xFFB42525),
  );
  static const stolen = StatusColor(
    'مسروقة',
    Color(0xFF8E1B1B),
    Color(0xFF8E1B1B),
    Color(0xFFFFFFFF),
  );
}

class SeverityColors {
  SeverityColors._();
  static const critical = StatusColor(
    'حرجة',
    Color(0xFFC62828),
    Color(0xFFC62828),
    Color(0xFFFFFFFF),
  );
  static const high = StatusColor(
    'عالية',
    Color(0xFFE0701B),
    Color(0xFFFCEBDD),
    Color(0xFFA34A0B),
  );
  static const medium = StatusColor(
    'متوسطة',
    Color(0xFFD4A20B),
    Color(0xFFFBF3D0),
    Color(0xFF6E5400),
  );
  static const low = StatusColor(
    'منخفضة',
    Color(0xFF6B8FA8),
    Color(0xFFE6EEF3),
    Color(0xFF3F5F75),
  );
}

class IncidentStatusColors {
  IncidentStatusColors._();
  static const newIncident = StatusColor(
    'جديد',
    Color(0xFF2459B8),
    Color(0xFFE5EDFB),
    Color(0xFF2459B8),
  );
  static const claimed = StatusColor(
    'مستلم',
    Color(0xFF0B5C73),
    Color(0xFFE3EFF2),
    Color(0xFF0B5C73),
  );
  static const inProgress = StatusColor(
    'قيد المعالجة',
    Color(0xFF8A5400),
    Color(0xFFFBF0DC),
    Color(0xFF8A5400),
  );
  static const escalated = StatusColor(
    'تم التصعيد',
    Color(0xFFA34A0B),
    Color(0xFFFCEBDD),
    Color(0xFFA34A0B),
  );
  static const inReview = StatusColor(
    'بانتظار المراجعة',
    Color(0xFF5E3F8F),
    Color(0xFFF1ECF8),
    Color(0xFF5E3F8F),
  );
  static const resolved = StatusColor(
    'تم الحل',
    Color(0xFF177A42),
    Color(0xFFE3F4EA),
    Color(0xFF177A42),
  );
  static const closed = StatusColor(
    'مغلق',
    Color(0xFF4F575F),
    Color(0xFFECEEEF),
    Color(0xFF4F575F),
  );
  static const falseAlarm = StatusColor(
    'إنذار كاذب',
    Color(0xFF5D656D),
    Color(0xFFFFFFFF),
    Color(0xFF5D656D),
  );
}

class CommandStatusColors {
  CommandStatusColors._();
  static const pendingApproval = StatusColor(
    'بانتظار الموافقة',
    Color(0xFF6E5400),
    Color(0xFFFBF3D0),
    Color(0xFF6E5400),
  );
  static const approved = StatusColor(
    'تمت الموافقة',
    Color(0xFF0B5C73),
    Color(0xFFE3EFF2),
    Color(0xFF0B5C73),
  );
  static const queued = StatusColor(
    'في قائمة الانتظار',
    Color(0xFF2459B8),
    Color(0xFFE5EDFB),
    Color(0xFF2459B8),
  );
  static const sent = StatusColor(
    'تم الإرسال',
    Color(0xFF2459B8),
    Color(0xFFE5EDFB),
    Color(0xFF2459B8),
  );
  static const executed = StatusColor(
    'تم التنفيذ',
    Color(0xFF177A42),
    Color(0xFFE3F4EA),
    Color(0xFF177A42),
  );
  static const failed = StatusColor(
    'فشل التنفيذ',
    Color(0xFFB42525),
    Color(0xFFFBE5E5),
    Color(0xFFB42525),
  );
  static const timeout = StatusColor(
    'انتهت المهلة الزمنية',
    Color(0xFFB42525),
    Color(0xFFFBE5E5),
    Color(0xFFB42525),
  );
  static const rejected = StatusColor(
    'مرفوض',
    Color(0xFFB42525),
    Color(0xFFFBE5E5),
    Color(0xFFB42525),
  );
  static const cancelled = StatusColor(
    'أُلغي',
    Color(0xFF3F464D),
    Color(0xFFECEEEF),
    Color(0xFF3F464D),
  );
}

class FeedbackColors {
  FeedbackColors._();
  static const success = StatusColor(
    'success',
    Color(0xFF1F9D55),
    Color(0xFFE3F4EA),
    Color(0xFF145F35),
  );
  static const warning = StatusColor(
    'warning',
    Color(0xFFD98A00),
    Color(0xFFFBF0DC),
    Color(0xFF6B4100),
  );
  static const danger = StatusColor(
    'danger',
    Color(0xFFC62828),
    Color(0xFFFBE5E5),
    Color(0xFF8E1B1B),
  );
  static const info = StatusColor(
    'info',
    Color(0xFF2F6FDB),
    Color(0xFFE5EDFB),
    Color(0xFF2459B8),
  );
  static const neutral = StatusColor(
    'neutral',
    Color(0xFF7A838C),
    Color(0xFFECEEEF),
    Color(0xFF3F464D),
  );
}

class AppRadius {
  AppRadius._();
  static const double rxs = 4;
  static const double rsm = 6;
  static const double rmd = 8;
  static const double rlg = 10;
  static const double rxl = 12;
  static const double r2xl = 14;
  static const double r3xl = 16;
  static const double rsheet = 22;
  static const double rfull = 999;
}

class AppSpacing {
  AppSpacing._();
  static const double s0_5 = 2;
  static const double s1 = 4;
  static const double s1_5 = 6;
  static const double s2 = 8;
  static const double s2_5 = 10;
  static const double s3 = 12;
  static const double s3_5 = 14;
  static const double s4 = 16;
  static const double s5 = 20;
  static const double s6 = 24;
  static const double s8 = 32;
  static const double s10 = 40;
  static const double s12 = 48;
  static const double s16 = 64;
}

class AppTextSize {
  AppTextSize._();
  static const double txs = 12;
  static const double tsm = 13;
  static const double tbase = 14;
  static const double tmd = 15;
  static const double tlg = 16;
  static const double txl = 18;
  static const double t2xl = 19;
  static const double t3xl = 22;
  static const double t4xl = 26;
  static const double t5xl = 28;
}

class AppFonts {
  AppFonts._();
  static const sans = 'IBM Plex Sans Arabic';
  static const mono = 'IBM Plex Mono';

  /// IBM Plex Mono has no Arabic letters: «كم», «د» and «اليوم» in a mono line take the Arabic face.
  static const monoFallback = [sans];
}

/// Base light theme. Bundle the IBM Plex fonts under assets/fonts and declare them in pubspec.yaml.
ThemeData buildAppTheme() {
  final base = ThemeData(
    useMaterial3: true,
    brightness: AppColors.dark ? Brightness.dark : Brightness.light,
    fontFamily: AppFonts.sans,
  );
  return base.copyWith(
    scaffoldBackgroundColor: AppColors.bg,
    colorScheme: base.colorScheme.copyWith(
      primary: AppColors.primary,
      onPrimary: Colors.white,
      surface: AppColors.surface,
      onSurface: AppColors.text,
      error: FeedbackColors.danger.solid,
      outline: AppColors.border,
    ),
    dividerColor: AppColors.divider,
  );
}
