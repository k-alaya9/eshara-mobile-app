// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appName => 'إشارة';

  @override
  String get appTagline => 'أمان · تتبع · تشغيل';

  @override
  String get loading => 'جارٍ التحميل…';

  @override
  String get restoringSession => 'جارٍ استعادة جلستك…';

  @override
  String get retry => 'إعادة المحاولة';

  @override
  String get cancel => 'إلغاء';

  @override
  String get back => 'رجوع';

  @override
  String get otherLanguage => 'English';

  @override
  String get languageArabic => 'العربية';

  @override
  String get languageEnglish => 'English';

  @override
  String errorReference(String reference) {
    return 'المرجع: $reference';
  }

  @override
  String get splashOfflineTitle => 'لا يوجد اتصال بالإنترنت';

  @override
  String get splashOfflineBody =>
      'تحقق من اتصال الشبكة وحاول مرة أخرى. إذا كانت لديك جلسة محفوظة، فسنفتح أحدث البيانات المحفوظة.';

  @override
  String get splashOpenSaved => 'فتح آخر بيانات محفوظة';

  @override
  String get splashMaintenanceTitle => 'النظام تحت الصيانة';

  @override
  String get splashMaintenanceBody =>
      'حاول مرة أخرى بعد قليل. ستظل التنبيهات الحرجة تصل إلى مركز المراقبة.';

  @override
  String get splashErrorTitle => 'تعذّر فتح التطبيق';

  @override
  String get splashConfigError =>
      'إعدادات الاتصال بالخادم غير مكتملة في هذا الإصدار.';

  @override
  String get welcomeSkip => 'تخطي';

  @override
  String get welcomeNext => 'التالي';

  @override
  String get welcomeStart => 'ابدأ';

  @override
  String get welcomeSlide1Title => 'تابع أسطولك لحظة بلحظة';

  @override
  String get welcomeSlide1Body =>
      'موقع كل مركبة وحالتها وسرعتها على الخريطة، مع تتبع الرحلات والمسارات.';

  @override
  String get welcomeSlide2Title => 'تنبيه فوري وقت الخطر';

  @override
  String get welcomeSlide2Body =>
      'سرقة، أو عبث بالجهاز، أو خروج من منطقة محددة، أو تجاوز للسرعة — يصلك تنبيه ويتخذ مركز المراقبة الإجراء اللازم.';

  @override
  String get welcomeSlide3Title => 'مركز مراقبة 24/7';

  @override
  String get welcomeSlide3Body =>
      'يتابع فريقنا الحوادث معك، ويمكنه إيقاف المركبة عن بُعد بعد الحصول على موافقتك.';

  @override
  String get loginTitle => 'تسجيل الدخول';

  @override
  String get loginSubtitle => 'تابع مركباتك وتنبيهاتك من أي مكان.';

  @override
  String get emailLabel => 'البريد الإلكتروني';

  @override
  String get passwordLabel => 'كلمة المرور';

  @override
  String get showPassword => 'إظهار كلمة المرور';

  @override
  String get hidePassword => 'إخفاء كلمة المرور';

  @override
  String get rememberMe => 'تذكرني';

  @override
  String get forgotPasswordLink => 'نسيت كلمة المرور؟';

  @override
  String get signInButton => 'دخول';

  @override
  String get monitoringCenter => 'مركز المراقبة 24/7';

  @override
  String get emailRequired => 'أدخل بريدك الإلكتروني.';

  @override
  String get emailInvalid => 'صيغة البريد غير صحيحة';

  @override
  String get passwordRequired => 'أدخل كلمة المرور.';

  @override
  String get loginErrorInvalid => 'البريد أو كلمة المرور غير صحيحة.';

  @override
  String get loginErrorDisabled =>
      'هذا الحساب معطّل. يُرجى التواصل مع مدير الشركة.';

  @override
  String get loginErrorLocked =>
      'تم قفل الحساب مؤقتاً بعد محاولات تسجيل دخول فاشلة. حاول مرة أخرى بعد قليل.';

  @override
  String get loginErrorOffline =>
      'لا يوجد اتصال بالإنترنت. تأكد من الشبكة وحاول مرة أخرى.';

  @override
  String get loginErrorRoleNotAllowed =>
      'تطبيق الهاتف مخصص لمدير الشركة ومدير الأسطول فقط. يُرجى استخدام منصة الويب.';

  @override
  String get loginErrorNoCompany =>
      'لم يُربط حسابك بشركة بعد. يُرجى التواصل مع مدير الشركة.';

  @override
  String get loginErrorActivation =>
      'يحتاج حسابك إلى التفعيل. يُرجى تفعيله أولاً من منصة الويب.';

  @override
  String get loginErrorRateLimited =>
      'عدد المحاولات كبير. حاول مرة أخرى بعد قليل.';

  @override
  String get loginErrorMaintenance =>
      'النظام قيد الصيانة. حاول مرة أخرى بعد قليل.';

  @override
  String get loginErrorGeneric => 'حدث خطأ. حاول مرة أخرى.';

  @override
  String get forgotTitle => 'نسيت كلمة المرور';

  @override
  String get forgotBody =>
      'أدخل بريدك الإلكتروني وسنرسل إليك رمزاً مكوّناً من 6 أرقام لتعيين كلمة مرور جديدة. صلاحية الرمز 15 دقيقة.';

  @override
  String get forgotSend => 'إرسال الرمز';

  @override
  String get forgotSending => 'جارٍ الإرسال…';

  @override
  String get forgotSentTitle => 'تحقق من بريدك الإلكتروني';

  @override
  String get forgotSentBody =>
      'إذا كان البريد الإلكتروني مسجلاً لدينا، فسيصلك الرمز خلال دقائق. يُرجى التحقق أيضاً من مجلد الرسائل غير المرغوب فيها.';

  @override
  String forgotResendIn(String time) {
    return 'إعادة الإرسال بعد $time';
  }

  @override
  String get forgotResend => 'إعادة الإرسال';

  @override
  String get forgotBackToLogin => 'العودة إلى تسجيل الدخول';

  @override
  String get forgotRateLimited =>
      'لقد طلبت عدداً كبيراً من الرموز. حاول مرة أخرى بعد قليل.';

  @override
  String get resetCodeLabel => 'الرمز';

  @override
  String get resetCodeInvalid => 'يجب أن يتكوّن الرمز من 6 أرقام.';

  @override
  String get newPasswordLabel => 'كلمة المرور الجديدة';

  @override
  String get confirmPasswordLabel => 'تأكيد كلمة المرور';

  @override
  String get passwordLength => 'يجب أن يتراوح طول كلمة المرور بين 8 و64 حرفاً.';

  @override
  String get passwordMismatch => 'كلمتا المرور غير متطابقتين.';

  @override
  String get resetSubmit => 'تعيين كلمة المرور';

  @override
  String get resetDone => 'تم تغيير كلمة المرور. ادخل بكلمة المرور الجديدة.';

  @override
  String get resetCodeWrong =>
      'الرمز غير صحيح أو انتهت صلاحيته. اطلب رمزاً جديداً.';

  @override
  String get sessionEndedTitle => 'تم تسجيل خروجك';

  @override
  String get sessionEndedBody =>
      'انتهت الجلسة لحماية حسابك. سجّل الدخول مجدداً للمتابعة.';

  @override
  String get sessionRevokedTitle => 'تم تسجيل خروجك من جهاز آخر';

  @override
  String get sessionRevokedBody =>
      'أنهى أحدهم (أنت أو مدير النظام) هذه الجلسة. إذا لم تكن أنت، فغيّر كلمة المرور.';

  @override
  String get sessionDisabledTitle => 'الحساب معطّل';

  @override
  String get sessionDisabledBody => 'تواصل مع مدير شركتك لإعادة التفعيل.';

  @override
  String get sessionCompanyTitle => 'اشتراك الشركة معلّق';

  @override
  String get sessionCompanyBody =>
      'يُرجى التواصل مع مدير الشركة أو فريق الدعم لإعادة التفعيل.';

  @override
  String get sessionPasswordTitle => 'تم تغيير كلمة المرور';

  @override
  String get sessionPasswordBody =>
      'انتهت صلاحية الجلسات بعد تغيير كلمة المرور. سجّل الدخول باستخدام كلمة المرور الجديدة.';

  @override
  String get signInAgain => 'تسجيل الدخول';

  @override
  String get logoutTitle => 'تسجيل الخروج؟';

  @override
  String get logoutBody =>
      'ستنتهي جلستك على هذا الجهاز، وكذلك على أي جهاز آخر سجّل الدخول باستخدام الحساب نفسه.';

  @override
  String get logoutConfirm => 'تسجيل الخروج';

  @override
  String get navHome => 'الرئيسية';

  @override
  String get navMap => 'الخريطة';

  @override
  String get navVehicles => 'المركبات';

  @override
  String get navAlerts => 'التنبيهات';

  @override
  String get navMore => 'المزيد';

  @override
  String homeGreeting(String name) {
    return 'مرحباً، $name';
  }

  @override
  String get homeGreetingNoName => 'مرحباً';

  @override
  String notificationsLabel(int count) {
    return 'الإشعارات، $count جديدة';
  }

  @override
  String get theftActive => 'وضع السرقة نشط';

  @override
  String get incidentOpen => 'حادث مفتوح';

  @override
  String incidentStatusLine(String status) {
    return 'الحادث: $status';
  }

  @override
  String get incidentStatusNew => 'جديد';

  @override
  String get incidentStatusAcknowledged => 'قيد المعالجة';

  @override
  String get incidentStatusInProgress => 'قيد المعالجة';

  @override
  String get incidentStatusActionPending => 'قيد المعالجة';

  @override
  String get incidentStatusEscalated => 'تم التصعيد';

  @override
  String get incidentStatusResolved => 'تم الحل';

  @override
  String get incidentStatusClosed => 'مغلق';

  @override
  String get incidentStatusFalsePositive => 'إنذار كاذب';

  @override
  String get incidentStatusUnknown => 'غير معروف';

  @override
  String agoMinutes(int count) {
    return 'منذ $count د';
  }

  @override
  String agoHours(int count) {
    return 'منذ $count س';
  }

  @override
  String agoDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'منذ $count يوم',
      many: 'منذ $count يوماً',
      few: 'منذ $count أيام',
      two: 'منذ يومين',
      one: 'منذ يوم',
    );
    return '$_temp0';
  }

  @override
  String get agoNow => 'الآن';

  @override
  String get yesterday => 'أمس';

  @override
  String get statusAll => 'الكل';

  @override
  String get statusMoving => 'متحركة';

  @override
  String get statusStopped => 'متوقفة';

  @override
  String get statusIdle => 'في وضع الخمول';

  @override
  String get statusOffline => 'غير متصلة';

  @override
  String get statusAlert => 'إنذار';

  @override
  String get latestAlerts => 'آخر التنبيهات المهمة';

  @override
  String get seeAll => 'الكل';

  @override
  String get needsAttention => 'يتطلب الانتباه';

  @override
  String get contactMonitoring => 'تواصل مع مركز المراقبة';

  @override
  String get severityLow => 'منخفضة';

  @override
  String get severityMedium => 'متوسطة';

  @override
  String get severityHigh => 'عالية';

  @override
  String get severityCritical => 'حرجة';

  @override
  String maintenanceOverdueKm(String km) {
    return 'متأخرة بمقدار $km كم';
  }

  @override
  String maintenanceOverdueDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'متأخرة منذ $days يوم',
      many: 'متأخرة منذ $days يوماً',
      few: 'متأخرة منذ $days أيام',
      two: 'متأخرة منذ يومين',
      one: 'متأخرة منذ يوم',
      zero: 'متأخرة منذ اليوم',
    );
    return '$_temp0';
  }

  @override
  String maintenanceDueKm(String km) {
    return 'تستحق بعد $km كم';
  }

  @override
  String maintenanceDueDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'تستحق بعد $days يوم',
      many: 'تستحق بعد $days يوماً',
      few: 'تستحق بعد $days أيام',
      two: 'تستحق بعد يومين',
      one: 'تستحق بعد يوم',
      zero: 'تستحق اليوم',
    );
    return '$_temp0';
  }

  @override
  String get badgeOverdue => 'متأخرة';

  @override
  String get badgeDueSoon => 'قريباً';

  @override
  String documentExpires(String date) {
    return 'تنتهي صلاحيته في $date';
  }

  @override
  String daysCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count يوم',
      many: '$count يوماً',
      few: '$count أيام',
      two: 'يومان',
      one: 'يوم واحد',
      zero: 'اليوم',
    );
    return '$_temp0';
  }

  @override
  String get documentInsurance => 'تأمين';

  @override
  String get documentRegistration => 'وثيقة تسجيل';

  @override
  String get documentLicense => 'رخصة';

  @override
  String get documentGeneric => 'وثيقة';

  @override
  String get maintenancePreventive => 'صيانة وقائية';

  @override
  String get maintenanceCorrective => 'صيانة تصحيحية';

  @override
  String get maintenanceInspection => 'فحص';

  @override
  String get maintenanceTires => 'إطارات';

  @override
  String get maintenanceOilChange => 'تبديل زيت المحرك';

  @override
  String get maintenanceBodywork => 'هيكل وطلاء';

  @override
  String get maintenanceOther => 'صيانة';

  @override
  String get allClearTitle => 'كل شيء على ما يرام';

  @override
  String get allClearBody =>
      'لا توجد تنبيهات مهمة أو عناصر تتطلب الانتباه حالياً.';

  @override
  String offlineBanner(String time) {
    return 'لا يوجد اتصال — آخر تحديث $time';
  }

  @override
  String get offlineBannerNoTime => 'لا يوجد اتصال';

  @override
  String staleBanner(String time) {
    return 'البيانات قديمة — آخر تحديث $time';
  }

  @override
  String get homeLoadError =>
      'تعذّر تحديث البيانات. نعرض أحدث البيانات المحفوظة.';

  @override
  String get homeLoadErrorNoCache => 'تعذّر جلب البيانات.';

  @override
  String get callMonitoring => 'الاتصال بمركز المراقبة';

  @override
  String get noMonitoringPhone => 'رقم مركز المراقبة غير متوفر في هذا الإصدار.';

  @override
  String get moreTitle => 'المزيد';

  @override
  String get moreIncidents => 'الحوادث';

  @override
  String moreIncidentsOpen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count حادث مفتوح',
      many: '$count حادثاً مفتوحاً',
      few: '$count حوادث مفتوحة',
      two: 'حادثان مفتوحان',
      one: 'حادث مفتوح واحد',
      zero: 'لا توجد حوادث مفتوحة',
    );
    return '$_temp0';
  }

  @override
  String get moreMaintenance => 'الصيانة والتذكيرات';

  @override
  String moreMaintenanceOverdue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count حالة صيانة متأخرة',
      many: '$count حالة صيانة متأخرة',
      few: '$count حالات صيانة متأخرة',
      two: 'حالتا صيانة متأخرتان',
      one: 'حالة صيانة متأخرة واحدة',
      zero: 'لا توجد صيانة متأخرة',
    );
    return '$_temp0';
  }

  @override
  String get moreNotifications => 'الإشعارات';

  @override
  String get moreProfile => 'الملف الشخصي';

  @override
  String get moreSettings => 'الإعدادات';

  @override
  String get moreSettingsSubtitle => 'اللغة، المظهر، الإشعارات، الأمان';

  @override
  String get moreContact => 'التواصل مع المراقبة';

  @override
  String get moreAbout => 'حول التطبيق والدعم';

  @override
  String get moreLogout => 'تسجيل الخروج';

  @override
  String get moreLanguage => 'اللغة';

  @override
  String get comingSoonTitle => 'قريباً';

  @override
  String get comingSoonBody => 'سيُتاح هذا القسم في المرحلة القادمة.';

  @override
  String get verifyTitle => 'رمز التحقق';

  @override
  String verifyBody(String email) {
    return 'أرسلنا رمزاً مكوّناً من 6 أرقام إلى البريد الإلكتروني المسجل في الحساب $email.';
  }

  @override
  String get verifyCodeLabel => 'رمز التحقق من 6 أرقام';

  @override
  String get verifySubmit => 'تحقق';

  @override
  String get verifyVerifying => 'جارٍ التحقق…';

  @override
  String verifyExpiresIn(String time) {
    return 'تنتهي صلاحية الرمز بعد $time';
  }

  @override
  String get verifyExpired => 'انتهت صلاحية الرمز. اطلب رمزاً جديداً.';

  @override
  String get verifyResend => 'إرسال رمز جديد';

  @override
  String get verifyBack => 'العودة إلى بيانات تسجيل الدخول';

  @override
  String get codeErrorFormat => 'اكتب الرمز المكوّن من 6 أرقام.';

  @override
  String get codeErrorInvalid =>
      'الرمز غير صحيح أو منتهي الصلاحية أو سبق استخدامه. حاول مرة أخرى أو اطلب رمزاً جديداً.';

  @override
  String get codeErrorRateLimited =>
      'لقد طلبت عدداً كبيراً من الرموز خلال ساعة واحدة. حاول مرة أخرى بعد قليل.';

  @override
  String get loginErrorNoEmail =>
      'لا يوجد بريد إلكتروني مرتبط بهذا الحساب لإرسال رمز التحقق. يُرجى التواصل مع مدير النظام.';

  @override
  String agoSeconds(int count) {
    return 'قبل $count ث';
  }

  @override
  String agoMinutesShort(int count) {
    return 'قبل $count د';
  }

  @override
  String agoHoursShort(int count) {
    return 'قبل $count س';
  }

  @override
  String agoDaysShort(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'قبل $count يوم',
      many: 'قبل $count يوماً',
      few: 'قبل $count أيام',
      two: 'قبل يومين',
      one: 'قبل يوم',
    );
    return '$_temp0';
  }

  @override
  String lastSeenAgo(String ago) {
    return 'آخر ظهور $ago';
  }

  @override
  String get statusStolen => 'مسروقة';

  @override
  String get unassignedDriver => 'غير مُعيّن';

  @override
  String speedValue(String speed) {
    return '$speed كم/س';
  }

  @override
  String get noValue => '—';

  @override
  String get vehiclesTitle => 'المركبات';

  @override
  String vehiclesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مركبة',
      many: '$count مركبة',
      few: '$count مركبات',
      two: 'مركبتان',
      one: 'مركبة واحدة',
      zero: 'لا توجد مركبات',
    );
    return '$_temp0';
  }

  @override
  String get vehiclesSearchHint => 'ابحث باللوحة أو الاسم';

  @override
  String get vehiclesEmptyTitle => 'لا توجد مركبات حتى الآن';

  @override
  String get vehiclesEmptyBody => 'تتم الإضافة والتعديل من لوحة الويب.';

  @override
  String get vehiclesNoResults => 'لا توجد مركبات';

  @override
  String get clearSearch => 'مسح البحث';

  @override
  String vehiclesTruncated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'نعرض أول $count مركبة.',
      many: 'نعرض أول $count مركبة.',
      few: 'نعرض أول $count مركبات.',
    );
    return '$_temp0';
  }

  @override
  String get vehiclesLoadError => 'تعذّر جلب المركبات.';

  @override
  String get mapSearchHint => 'ابحث باستخدام رقم اللوحة أو الاسم';

  @override
  String get mapFilterEmpty => 'لا توجد مركبات بهذه الحالة';

  @override
  String get mapNoPositions => 'لا تتوفر مواقع للمركبات حتى الآن.';

  @override
  String get mapReconnecting => 'جارٍ إعادة الاتصال…';

  @override
  String get speedLabel => 'السرعة';

  @override
  String get ignitionLabel => 'الإشعال';

  @override
  String get ignitionOn => 'قيد التشغيل';

  @override
  String get ignitionOff => 'مطفأ';

  @override
  String get lastUpdateLabel => 'آخر تحديث';

  @override
  String get detailsButton => 'التفاصيل';

  @override
  String get followButton => 'تتبّع';

  @override
  String get closeCard => 'إغلاق';

  @override
  String get lastSeenLabel => 'آخر ظهور';

  @override
  String get gpsLabel => 'GPS';

  @override
  String get gpsStrong => 'قوية';

  @override
  String get gpsWeak => 'ضعيفة';

  @override
  String get gpsNone => 'غير متوفرة';

  @override
  String gpsSatellites(String quality, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count قمر',
      many: '$count قمراً',
      few: '$count أقمار',
      two: 'قمران',
      one: 'قمر واحد',
      zero: 'لا توجد أقمار',
    );
    return '$quality · $_temp0';
  }

  @override
  String get odometerLabel => 'العداد';

  @override
  String odometerValue(String km) {
    return '$km كم';
  }

  @override
  String get driverLabel => 'السائق';

  @override
  String get callDriver => 'اتصال بالسائق';

  @override
  String get deviceLabel => 'الجهاز';

  @override
  String get deviceOnline => 'متصل';

  @override
  String get deviceOffline => 'غير متصل';

  @override
  String get noDevice => 'لا يوجد جهاز مرتبط';

  @override
  String get noOpenIncident => 'لا يوجد حادث مفتوح لهذه المركبة';

  @override
  String get linkTrips => 'الرحلات';

  @override
  String get linkAlerts => 'التنبيهات';

  @override
  String get linkGeofences => 'المناطق';

  @override
  String get linkMonitoring => 'المراقبة';

  @override
  String vehicleOfflineNotice(String ago) {
    return 'المركبة غير متصلة — آخر ظهور $ago';
  }

  @override
  String get detailsLoadError => 'تعذّر جلب بيانات المركبة.';

  @override
  String get mapShowAll => 'عرض كل المركبات';

  @override
  String get alertsTitle => 'التنبيهات';

  @override
  String get markAllRead => 'تعليم الكل كمقروء';

  @override
  String get tabAll => 'الكل';

  @override
  String get tabCritical => 'حرجة';

  @override
  String get tabUnread => 'غير مقروءة';

  @override
  String get today => 'اليوم';

  @override
  String get alertsEmpty => 'لا توجد تنبيهات';

  @override
  String get alertsAllRead => 'تمت قراءة جميع التنبيهات';

  @override
  String get alertsLoadError => 'تعذّر جلب التنبيهات.';

  @override
  String get alertStatusNew => 'جديد';

  @override
  String get alertStatusAcknowledged => 'تم الاطلاع';

  @override
  String get alertStatusIncident => 'مرتبط بحادث';

  @override
  String get alertStatusResolved => 'تم الحل';

  @override
  String get alertStatusCleared => 'زال · بحاجة إلى مراجعة';

  @override
  String get unreadLabel => 'غير مقروء';

  @override
  String get alertNotAvailable => 'التنبيه غير متاح';

  @override
  String get alertNotAvailableBody =>
      'قد يكون التنبيه تابعاً لشركة أخرى أو قد حُذف.';

  @override
  String get locationUnavailable => 'الموقع غير متوفر';

  @override
  String get factVehicle => 'المركبة';

  @override
  String get factDriver => 'السائق';

  @override
  String get factSpeedAtTime => 'السرعة حينها';

  @override
  String get factRepeat => 'التكرار';

  @override
  String get factStatus => 'الحالة';

  @override
  String repeatValue(int count) {
    return '×$count';
  }

  @override
  String incidentNumber(String number) {
    return 'الحادث $number';
  }

  @override
  String get openVehicle => 'فتح المركبة';

  @override
  String get callMonitoringButton => 'اتصل بالمراقبة';

  @override
  String alertsShowingCache(String time) {
    return 'يتم عرض أحدث البيانات · $time';
  }

  @override
  String get tripsTitle => 'الرحلات';

  @override
  String get periodToday => 'اليوم';

  @override
  String get periodYesterday => 'أمس';

  @override
  String get periodWeek => '7 أيام';

  @override
  String get periodCustom => 'مخصص';

  @override
  String get summaryTrips => 'الرحلات';

  @override
  String get summaryDistance => 'المسافة';

  @override
  String get summaryDriving => 'وقت القيادة';

  @override
  String get tripsEmpty => 'لا توجد رحلات خلال هذه الفترة';

  @override
  String get changePeriod => 'تغيير الفترة';

  @override
  String get tripsLoadError => 'تعذّر جلب الرحلات.';

  @override
  String get tripStart => 'انطلاق';

  @override
  String get tripEnd => 'وصول';

  @override
  String distanceValue(String km) {
    return '$km كم';
  }

  @override
  String minutesValue(int minutes) {
    return '$minutes د';
  }

  @override
  String get routeDistance => 'المسافة';

  @override
  String get routeDuration => 'المدة';

  @override
  String get routeMaxSpeed => 'أقصى سرعة';

  @override
  String get routeStops => 'التوقفات';

  @override
  String get routeNeedsConnection => 'يتطلب عرض المسار اتصالاً بالإنترنت';

  @override
  String get routeLoadError => 'تعذّر جلب المسار.';

  @override
  String get routeNoPoints => 'لا توجد نقاط مسجلة لهذه الرحلة.';

  @override
  String get routeSimplified => 'المسار طويل، وقد عُرض بصورة مبسطة.';

  @override
  String get playLabel => 'تشغيل';

  @override
  String get pauseLabel => 'إيقاف';

  @override
  String playbackSpeed(int speed) {
    return 'سرعة التشغيل ×$speed';
  }

  @override
  String routeTitle(String number) {
    return 'رحلة $number';
  }

  @override
  String get drivingEventSpeeding => 'تجاوز السرعة';

  @override
  String get drivingEventBraking => 'فرملة قوية';

  @override
  String get drivingEventAcceleration => 'تسارع قوي';

  @override
  String get drivingEventCornering => 'انعطاف حاد';

  @override
  String get incidentsTitle => 'الحوادث';

  @override
  String get incidentsTabAll => 'الكل';

  @override
  String get incidentsTabOpen => 'مفتوحة';

  @override
  String get incidentsTabClosed => 'مغلقة';

  @override
  String get incidentsSectionOpen => 'مفتوحة';

  @override
  String get incidentsSectionRecent => 'الأخيرة';

  @override
  String get incidentsEmpty => 'لا توجد حوادث';

  @override
  String get incidentsEmptyBody => 'سيظهر هنا أي حادث يُفتح على إحدى مركباتك.';

  @override
  String get incidentsLoadError => 'تعذّر التحميل';

  @override
  String get incidentTypeTheft => 'سرقة';

  @override
  String get incidentResponsible => 'المسؤول';

  @override
  String get awaitingClaim => 'بانتظار الاستلام';

  @override
  String get monitoringCentre => 'مركز المراقبة';

  @override
  String get progressTitle => 'مراحل المعالجة';

  @override
  String get eventsTitle => 'أهم الأحداث';

  @override
  String get incidentClosedNotice =>
      'الحادث مغلق. يُرجى التواصل مع مركز المراقبة عند الحاجة إلى المساعدة.';

  @override
  String get messagesUnavailable =>
      'المراسلة مع مركز المراقبة غير متاحة عبر التطبيق حالياً. يُرجى الاتصال بالمركز.';

  @override
  String get incidentNotAvailable => 'الحادث غير متاح';

  @override
  String get eventCreated => 'تم فتح الحادث';

  @override
  String get eventClaimed => 'استلمه مركز المراقبة';

  @override
  String get eventVerified => 'تم التحقق';

  @override
  String get eventWorkStarted => 'بدأت المعالجة';

  @override
  String get eventEscalated => 'تصعيد';

  @override
  String get eventActionRequested => 'طُلب إجراء';

  @override
  String get eventActionApproved => 'تمت الموافقة على الإجراء';

  @override
  String get eventActionRejected => 'تم رفض الإجراء';

  @override
  String get eventActionExecuted => 'تم تنفيذ الإجراء';

  @override
  String get eventResolved => 'تم حل الحادث';

  @override
  String get eventClosed => 'تم إغلاق الحادث';

  @override
  String get eventFalsePositive => 'إنذار كاذب';

  @override
  String get eventReopened => 'أُعيد فتح الحادث';

  @override
  String get eventStatusChanged => 'تغيّرت الحالة';

  @override
  String get sensitiveActions => 'إجراءات حساسة (حسب صلاحيتك)';

  @override
  String get sensitiveNote =>
      'تتطلب الإجراءات الحساسة إعادة إدخال كلمة المرور ومتابعة مركز المراقبة.';

  @override
  String get theftReportButton => 'الإبلاغ عن سرقة (وضع السرقة)';

  @override
  String get theftActiveButton => 'وضع السرقة نشط';

  @override
  String theftSinceMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'مبلّغ عن سرقتها منذ $count دقيقة',
      many: 'مبلّغ عن سرقتها منذ $count دقيقة',
      few: 'مبلّغ عن سرقتها منذ $count دقائق',
      two: 'مبلّغ عن سرقتها منذ دقيقتين',
      one: 'مبلّغ عن سرقتها منذ دقيقة',
      zero: 'مبلّغ عن سرقتها الآن',
    );
    return '$_temp0';
  }

  @override
  String theftSinceHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'مبلّغ عن سرقتها منذ $count ساعة',
      many: 'مبلّغ عن سرقتها منذ $count ساعة',
      few: 'مبلّغ عن سرقتها منذ $count ساعات',
      two: 'مبلّغ عن سرقتها منذ ساعتين',
      one: 'مبلّغ عن سرقتها منذ ساعة',
    );
    return '$_temp0';
  }

  @override
  String get theftSinceUnknown => 'مبلّغ عن سرقتها';

  @override
  String get liveBadge => 'مباشر';

  @override
  String get monitoringFollowing => 'مركز المراقبة يتابع الحالة';

  @override
  String get placeLabel => 'المكان';

  @override
  String get placeUnknown => 'غير معروف';

  @override
  String get openIncidentButton => 'فتح الحادث';

  @override
  String get cancelTheft => 'إلغاء وضع السرقة';

  @override
  String get theftEnded => 'انتهى وضع السرقة.';

  @override
  String theftStep(int step, String plate) {
    return 'الخطوة $step من 3 · $plate';
  }

  @override
  String get theftIntro =>
      'يتابع مركز المراقبة المركبة لحظياً، ويُحدَّث موقعها بوتيرة أسرع.';

  @override
  String get theftReasonTitle => 'ما الذي حدث؟';

  @override
  String get reasonNotInPlace => 'المركبة ليست في موقعها';

  @override
  String get reasonDriverReported => 'السائق بلّغ';

  @override
  String get reasonSuspicious => 'حركة مشبوهة';

  @override
  String get reasonOther => 'سبب آخر';

  @override
  String get theftDetails => 'تفاصيل';

  @override
  String get theftDetailsRequired => 'أدخل 10 أحرف على الأقل.';

  @override
  String get theftIncidentTitle => 'ربط الحادث';

  @override
  String get theftNewIncident => 'فتح حادث سرقة جديد';

  @override
  String get theftLinkIncident => 'ربط بحادث مفتوح';

  @override
  String get confirmIdentity => 'أكّد هويتك';

  @override
  String get theftActivate => 'تفعيل وضع السرقة';

  @override
  String get nextButton => 'التالي';

  @override
  String get pleaseWait => 'يرجى الانتظار…';

  @override
  String get wrongPassword => 'كلمة المرور غير صحيحة.';

  @override
  String wrongPasswordLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'كلمة المرور غير صحيحة. تبقّت لك $count محاولة.',
      many: 'كلمة المرور غير صحيحة. تبقّت لك $count محاولة.',
      few: 'كلمة المرور غير صحيحة. تبقّت لك $count محاولات.',
      two: 'كلمة المرور غير صحيحة. تبقّت لك محاولتان.',
      one: 'كلمة المرور غير صحيحة. تبقّت لك محاولة واحدة.',
    );
    return '$_temp0';
  }

  @override
  String get reauthLocked =>
      'تجاوزت عدد المحاولات المسموح به. يُرجى الاتصال بمركز المراقبة أو المحاولة مجدداً بعد قليل.';

  @override
  String get reauthFailed => 'تعذّر التحقق. حاول مرة أخرى.';

  @override
  String get theftOffline =>
      'يتطلب التفعيل اتصالاً بالإنترنت. يُرجى الاتصال بمركز المراقبة مباشرة.';

  @override
  String get theftNotAllowed => 'ليست لديك صلاحية تنفيذ هذه العملية.';

  @override
  String get theftActivated =>
      'وضع السرقة مفعّل. بدأ مركز المراقبة بمتابعة المركبة.';

  @override
  String get theftUncertain =>
      'لم نتلقَّ تأكيداً نهائياً. نتحقق من حالة المركبة قبل إجراء أي محاولة جديدة.';

  @override
  String get theftCancelTitle => 'إلغاء وضع السرقة';

  @override
  String get endRecovered => 'تم استرداد المركبة';

  @override
  String get endFalseReport => 'بلاغ غير صحيح';

  @override
  String get endOther => 'سبب آخر';

  @override
  String get theftCancelled =>
      'تم إلغاء وضع السرقة. لا يزال الحادث قيد متابعة مركز المراقبة.';

  @override
  String get cancelNeedsConnection => 'يلزم الاتصال بالإنترنت لإلغاء الوضع';

  @override
  String get commandsTitle => 'أوامر المركبة';

  @override
  String get requestCommand => 'طلب أمر';

  @override
  String get currentRequest => 'الطلب الحالي';

  @override
  String get previousRequests => 'الطلبات السابقة';

  @override
  String get commandsEmpty => 'لا توجد أوامر';

  @override
  String get commandsFooter =>
      'تتطلب الأوامر الحساسة موافقة مركز المراقبة، ولا تُنفّذ إلا بعد توقف المركبة.';

  @override
  String get cmdPendingApproval => 'بانتظار الموافقة';

  @override
  String get cmdApproved => 'تمت الموافقة';

  @override
  String get cmdQueued => 'في قائمة الانتظار';

  @override
  String get cmdSent => 'تم الإرسال';

  @override
  String get cmdAcknowledged => 'تم الاستلام';

  @override
  String get cmdCompleted => 'تم التنفيذ';

  @override
  String get cmdRejected => 'مرفوض';

  @override
  String get cmdFailed => 'فشل التنفيذ';

  @override
  String get cmdTimeout => 'انتهت المهلة الزمنية';

  @override
  String get cmdCancelled => 'أُلغي';

  @override
  String get cmdUnknown => 'غير معروف';

  @override
  String waitingStop(String speed) {
    return 'بانتظار توقف المركبة ($speed كم/س)';
  }

  @override
  String commandStep(int step, int total, String plate) {
    return 'الخطوة $step من $total · $plate';
  }

  @override
  String get chooseCommand => 'اختر الأمر';

  @override
  String get tagImmediate => 'فوري';

  @override
  String get tagNoApproval => 'دون موافقة';

  @override
  String get tagSensitive => 'حساس';

  @override
  String get tagApproval => 'بموافقة مركز المراقبة';

  @override
  String get tagWhenStopped => 'عند التوقف';

  @override
  String get openRequestExists => 'يوجد طلب قيد المتابعة';

  @override
  String get reasonAndWarnings => 'السبب والتحذيرات';

  @override
  String get movingWarning => 'المركبة تتحرك. لن يُنفّذ الأمر إلا بعد توقفها.';

  @override
  String get approvalWarning => 'يتطلب هذا الأمر موافقة مركز المراقبة.';

  @override
  String get speedNow => 'السرعة الآن';

  @override
  String get executionLabel => 'التنفيذ';

  @override
  String get whenSpeedBelow => 'عندما تقل السرعة عن 5 كم/س';

  @override
  String get immediately => 'فوراً';

  @override
  String get reasonLabel => 'السبب';

  @override
  String get reasonHint => 'ما سبب طلب هذا الأمر؟';

  @override
  String get reasonLength => 'يجب أن يتراوح طول السبب بين 10 و500 حرف';

  @override
  String get sendRequest => 'إرسال الطلب';

  @override
  String get commandSent =>
      'تم إرسال الطلب. يمكنك متابعة حالته من شاشة أوامر المركبة.';

  @override
  String get commandNeedsConnection => 'يلزم الاتصال بالإنترنت لإرسال الأمر';

  @override
  String get commandNotSupported => 'جهاز المركبة لا يدعم هذا الأمر.';

  @override
  String get commandNotAllowed =>
      'لا تسمح سياسة الشركة أو صلاحياتك بتنفيذ هذا الأمر.';

  @override
  String get commandRecentSignIn =>
      'يتطلب هذا الأمر تسجيل دخول حديثاً. سجّل الخروج ثم سجّل الدخول مجدداً.';

  @override
  String get commandUncertain =>
      'لم نتلقَّ تأكيداً نهائياً. ربما أُرسل الطلب بالفعل. تحقق من القائمة قبل إرساله مرة أخرى.';

  @override
  String get resendSame => 'أعد إرسال الطلب نفسه';

  @override
  String get discardRequest => 'تجاهل';

  @override
  String get noCommandsAvailable => 'لا توجد أوامر متاحة لهذه المركبة.';

  @override
  String get commandRequestedAt => 'تم تقديم الطلب';

  @override
  String get commandQueuedAt => 'أُضيف إلى قائمة الانتظار';

  @override
  String get commandSentAt => 'تم الإرسال إلى الجهاز';

  @override
  String get commandAckAt => 'استلمه الجهاز';

  @override
  String get commandFinishedAt => 'اكتمل التنفيذ';

  @override
  String get commandResult => 'النتيجة';

  @override
  String get linkCommands => 'الأوامر';

  @override
  String commandFor(String plate) {
    return 'لـ $plate';
  }

  @override
  String get loadMore => 'عرض المزيد';

  @override
  String get commandDetails => 'تفاصيل الطلب';

  @override
  String commandReasonShown(String reason) {
    return 'السبب: $reason';
  }

  @override
  String get commandsNoAccess => 'ليست لديك صلاحية عرض أوامر هذه المركبة.';

  @override
  String get stageOverdue => 'متأخرة';

  @override
  String get stageDue => 'مستحقة';

  @override
  String get stageUpcoming => 'قادمة';

  @override
  String wasDueAtKm(String km) {
    return 'كانت مستحقة عند $km كم';
  }

  @override
  String wasDueOn(String date) {
    return 'كان موعد الاستحقاق في $date';
  }

  @override
  String dueAtKm(String km) {
    return 'مستحقة عند $km كم';
  }

  @override
  String dueOn(String date) {
    return 'موعد الاستحقاق: $date';
  }

  @override
  String get emptyOverdue => 'لا توجد أعمال صيانة متأخرة';

  @override
  String get emptyDue => 'لا توجد أعمال صيانة مستحقة';

  @override
  String get emptyUpcoming => 'لا توجد أعمال صيانة قادمة';

  @override
  String get expiringDocuments => 'وثائق قاربت صلاحيتها على الانتهاء';

  @override
  String get driverLicence => 'رخصة سائق';

  @override
  String get maintenancePartial =>
      'تعذّرت قراءة بيانات الصيانة لبعض المركبات. اسحب الشاشة للتحديث.';

  @override
  String get maintenanceLoadError => 'تعذّر تحميل بيانات الصيانة.';

  @override
  String zonesHeader(String name) {
    return '$name · المناطق';
  }

  @override
  String get linkedZones => 'المناطق المرتبطة';

  @override
  String zonesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count منطقة',
      few: '$count مناطق',
      two: 'منطقتان',
      one: 'منطقة واحدة',
      zero: 'لا توجد مناطق',
    );
    return '$_temp0';
  }

  @override
  String get zonesEmpty => 'لا توجد مناطق مرتبطة بهذه المركبة';

  @override
  String get zonesEmptyBody =>
      'يمكن لمدير الشركة إنشاء المناطق وربطها من لوحة الويب.';

  @override
  String get zonesError => 'تعذّر تحميل المناطق.';

  @override
  String get zoneInside => 'داخل المنطقة';

  @override
  String get zoneOutside => 'خارج المنطقة';

  @override
  String get zoneUnknown => 'غير معروف';

  @override
  String zoneCircle(String size) {
    return 'دائرة $size';
  }

  @override
  String get zonePolygon => 'مضلّع';

  @override
  String metres(String value) {
    return '$value م';
  }

  @override
  String kilometres(String value) {
    return '$value كم';
  }

  @override
  String get triggerEntry => 'تنبيه عند الدخول';

  @override
  String get triggerExit => 'تنبيه عند الخروج';

  @override
  String get triggerBoth => 'دخول وخروج';

  @override
  String get triggerStay => 'مكوث';

  @override
  String get zoneNoRules => 'بدون قواعد';

  @override
  String get zoneScheduled => 'وفق جدول زمني';

  @override
  String get zoneCritical => 'حرجة';

  @override
  String get recentCrossings => 'أحدث حالات الدخول والخروج';

  @override
  String enteredZone(String name) {
    return 'دخل $name';
  }

  @override
  String exitedZone(String name) {
    return 'خرج من $name';
  }

  @override
  String stayedZone(String name) {
    return 'مكث في $name';
  }

  @override
  String get noCrossings =>
      'لم تُسجّل أي حالات دخول أو خروج خلال الأيام السبعة الماضية';

  @override
  String get unknownZoneName => 'منطقة';

  @override
  String get editButton => 'تعديل';

  @override
  String get saveButton => 'حفظ';

  @override
  String get fullNameLabel => 'الاسم';

  @override
  String get phoneLabel => 'الهاتف';

  @override
  String get companyLabel => 'الشركة';

  @override
  String get roleLabel => 'الدور';

  @override
  String get nameLength => 'يجب أن يتراوح طول الاسم بين حرفين و60 حرفاً';

  @override
  String get phoneInvalid => 'رقم الهاتف غير صحيح. مثال: 0933 507 112';

  @override
  String get profileAdminNote =>
      'لا يمكن تغيير البريد الإلكتروني والشركة والدور إلا من قِبل مدير النظام.';

  @override
  String get profileSaved => 'تم حفظ الملف الشخصي';

  @override
  String get profileLoadError => 'تعذّر تحميل الملف الشخصي.';

  @override
  String get profileOffline => 'يتطلب التعديل الاتصال بالإنترنت.';

  @override
  String get profileNotEditable =>
      'لا يمكنك تعديل الملف الشخصي حالياً. يُرجى تفعيل حسابك أولاً.';

  @override
  String get roleCompanyAdmin => 'مدير شركة';

  @override
  String get roleFleetManager => 'مدير أسطول';

  @override
  String get appearanceLabel => 'المظهر';

  @override
  String get themeLight => 'فاتح';

  @override
  String get themeDark => 'داكن';

  @override
  String get themeSystem => 'حسب النظام';

  @override
  String get languageDeviceNote =>
      'يتغير اتجاه الواجهة فوراً، وتُحفظ اللغة على هذا الجهاز.';

  @override
  String get notifySettingsSubtitle => 'السرقة، الحوادث، الأوامر، التنبيهات';

  @override
  String get notifyTheft => 'السرقة';

  @override
  String get notifyTheftHint => 'عند تفعيل وضع السرقة على إحدى المركبات';

  @override
  String get notifyIncidents => 'الحوادث';

  @override
  String get notifyIncidentsHint =>
      'حادث جديد، أو تعيين، أو تصعيد، أو إعادة فتح';

  @override
  String get notifyCommands => 'الأوامر';

  @override
  String get notifyCommandsHint => 'عند تغير حالة أمر أرسلته إلى إحدى المركبات';

  @override
  String get notifyAlerts => 'التنبيهات';

  @override
  String get notifyAlertsHint => 'التنبيهات التي يتم رصدها على مركباتك';

  @override
  String get notifyMinSeverity => 'أقل درجة خطورة';

  @override
  String get notifySeverityLow => 'منخفضة';

  @override
  String get notifySeverityMedium => 'متوسطة';

  @override
  String get notifySeverityHigh => 'عالية';

  @override
  String get notifySeverityCritical => 'حرجة';

  @override
  String get notifyBlockedByPhone =>
      'الإشعارات معطّلة لتطبيق إشارة من إعدادات الهاتف.';

  @override
  String get notifySaveFailed => 'تعذّر حفظ التعديل. حاول مرة أخرى.';

  @override
  String get notifyTestButton => 'إرسال إشعار تجريبي';

  @override
  String get notifyTestSent =>
      'تم الإرسال. من المفترض أن يصل الإشعار إلى هاتفك خلال لحظات.';

  @override
  String get notifyTestDryRun =>
      'الخادم في وضع الاختبار؛ لذلك لن يصل إشعار إلى هاتفك.';

  @override
  String get notifyTestNoDevice =>
      'هذا الهاتف غير مسجل بعد. حاول مرة أخرى بعد قليل.';

  @override
  String get notifyTestFailed => 'تعذّر إرسال الإشعار التجريبي. حاول مرة أخرى.';

  @override
  String get securityTitle => 'الأمان';

  @override
  String get securitySubtitle => 'كلمة المرور، تطبيق المصادقة، الجلسات';

  @override
  String get changePasswordTitle => 'تغيير كلمة المرور';

  @override
  String get currentPasswordLabel => 'كلمة المرور الحالية';

  @override
  String get ruleLength => '12 حرفاً على الأقل';

  @override
  String get ruleCase => 'حرف كبير وحرف صغير';

  @override
  String get ruleDigit => 'رقم واحد على الأقل';

  @override
  String get ruleSymbol => 'رمز واحد على الأقل';

  @override
  String get currentPasswordRequired => 'اكتب كلمة المرور الحالية';

  @override
  String get currentPasswordInvalid => 'كلمة المرور الحالية غير صحيحة';

  @override
  String get passwordRateLimited =>
      'عدد المحاولات كبير. حاول مرة أخرى بعد قليل.';

  @override
  String get passwordWeak => 'كلمة المرور لا تستوفي الشروط المطلوبة';

  @override
  String get passwordSame =>
      'يجب أن تختلف كلمة المرور الجديدة عن كلمة المرور الحالية.';

  @override
  String get passwordHistory =>
      'سبق أن استخدمت كلمة المرور هذه. اختر كلمة مرور جديدة.';

  @override
  String get passwordChanged =>
      'تم تغيير كلمة المرور وإنهاء الجلسات على الأجهزة الأخرى.';

  @override
  String get passwordOffline => 'يتطلب تغيير كلمة المرور اتصالاً بالإنترنت.';

  @override
  String get changePasswordButton => 'غيّر كلمة المرور';

  @override
  String get appVersionLabel => 'نسخة التطبيق';

  @override
  String get lastDataUpdate => 'آخر تحديث للبيانات';

  @override
  String get notYet => 'لم يحدث بعد';

  @override
  String get monitoringAllDay => 'مركز المراقبة 24/7';

  @override
  String get supportLabel => 'الدعم الفني';

  @override
  String get licencesLabel => 'التراخيص مفتوحة المصدر';

  @override
  String get sessionsTitle => 'الجلسات النشطة';

  @override
  String get thisDevice => 'هذا الجهاز';

  @override
  String get otherSession => 'جلسة على جهاز آخر';

  @override
  String sessionStarted(String time) {
    return 'بدأت في $time';
  }

  @override
  String sessionLastActive(String time) {
    return 'آخر نشاط: $time';
  }

  @override
  String get sessionCurrent => 'الحالي';

  @override
  String get sessionConnected => 'متصل الآن';

  @override
  String get endSession => 'إنهاء';

  @override
  String get endSessionTitle => 'هل تريد إنهاء هذه الجلسة؟';

  @override
  String get endSessionBody =>
      'سيتم تسجيل الخروج من الحساب على الجهاز الآخر فوراً.';

  @override
  String get sessionsError => 'تعذّر تحميل الجلسات.';

  @override
  String get sessionEndFailed => 'تعذّر إنهاء الجلسة. حاول مرة أخرى.';

  @override
  String get sessionEndNotAllowed => 'ليست لديك صلاحية إنهاء هذه الجلسة.';

  @override
  String get sessionsOneAtATime =>
      'يسمح الحساب بجلسة واحدة فقط في كل مرة؛ يؤدي تسجيل الدخول من جهاز آخر إلى تسجيل الخروج من الجهاز الأول.';

  @override
  String get signOutEverywhere => 'الخروج من كل الأجهزة';

  @override
  String get signOutEverywhereTitle => 'الخروج من كل الأجهزة؟';

  @override
  String get signOutEverywhereBody =>
      'سيتم إنهاء جميع جلسات حسابك، بما فيها جلسة هذا الجهاز، وستعود إلى شاشة تسجيل الدخول.';

  @override
  String get signOutEverywhereConfirm => 'تسجيل الخروج من جميع الأجهزة';

  @override
  String get signOutEverywhereFailed =>
      'لم نتلقَّ تأكيداً من الخادم، لذلك لم تُنهَ الجلسات. حاول مرة أخرى.';

  @override
  String get actionNeedsConnection => 'تتطلب هذه العملية اتصالاً بالإنترنت.';

  @override
  String get homeVehiclesUnit => 'مركبة';

  @override
  String homeMovingNow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مركبة تتحرك الآن',
      many: '$count مركبة تتحرك الآن',
      few: '$count مركبات تتحرك الآن',
      two: 'مركبتان تتحركان الآن',
      one: 'مركبة واحدة تتحرك الآن',
    );
    return '$_temp0';
  }

  @override
  String get homeNoneMoving => 'لا توجد مركبات تتحرك حالياً';

  @override
  String get pulseAlerts => 'تنبيهات مفتوحة';

  @override
  String get pulseIncidents => 'حوادث مفتوحة';

  @override
  String get pulseMaintenance => 'صيانة متأخرة';

  @override
  String get homeLiveMap => 'الخريطة المباشرة';

  @override
  String get openMap => 'عرض الخريطة';

  @override
  String get onTheRoad => 'على الطريق الآن';

  @override
  String mapUpdated(String time) {
    return 'آخر تحديث $time';
  }

  @override
  String get homeMonitoringBody =>
      'فريق المراقبة مستعد للتعامل مع أي حالة طارئة';

  @override
  String get callShort => 'اتصل';

  @override
  String get homeNoPositions => 'لا تتوفر مواقع حتى الآن';

  @override
  String get speedUnit => 'كم/س';

  @override
  String get themeDeviceNote =>
      'يُطبّق فوراً ويُحفظ على هذا الجهاز. يتبع خيار «حسب النظام» إعدادات الهاتف.';

  @override
  String get vehicleAlertsTitle => 'تنبيهات المركبة';

  @override
  String get vehicleAlertsEmpty =>
      'لا توجد تنبيهات لهذه المركبة خلال الأيام الثلاثين الماضية';

  @override
  String get filtersTitle => 'الفلاتر';

  @override
  String get filtersStatus => 'الحالة';

  @override
  String get filtersGroup => 'المجموعة';

  @override
  String get filtersBranch => 'الفرع';

  @override
  String filtersShow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'عرض $count مركبة',
      many: 'عرض $count مركبة',
      few: 'عرض $count مركبات',
      two: 'عرض مركبتين',
      one: 'عرض مركبة واحدة',
      zero: 'عرض 0 مركبة',
    );
    return '$_temp0';
  }

  @override
  String get filtersClear => 'مسح الكل';

  @override
  String get filtersClearAction => 'مسح الفلاتر';

  @override
  String get mapMyLocation => 'موقعي';

  @override
  String get mapYouAreHere => 'موقعك';

  @override
  String get locationDenied =>
      'تعذّر تحديد موقعك لأن إذن الوصول إلى الموقع مرفوض. يُرجى تفعيله من إعدادات الهاتف.';

  @override
  String get locationServiceOff =>
      'خدمة الموقع معطّلة على الهاتف. فعّلها وحاول مرة أخرى.';

  @override
  String get locationOpenSettings => 'فتح الإعدادات';

  @override
  String get locationFixFailed => 'تعذّر تحديد موقعك حالياً. حاول مرة أخرى.';

  @override
  String get offlineMapsTitle => 'الخرائط بدون إنترنت';

  @override
  String get offlineMapsIntro =>
      'قم بتنزيل خريطة البلد مرة واحدة، وبعد ذلك ستعمل الخريطة دون اتصال بالإنترنت.';

  @override
  String get offlineMapsNone => 'لا توجد خريطة مُنزّلة';

  @override
  String get offlineMapsWifiOnly => 'التنزيل عبر Wi-Fi فقط';

  @override
  String get offlineMapsWifiOnlyNote =>
      'قد يصل حجم الخرائط إلى مئات الميغابايت. كما تُنزّل التحديثات تلقائياً عبر Wi-Fi.';

  @override
  String offlineMapsInstalled(Object version) {
    return 'منزّلة · $version';
  }

  @override
  String offlineMapsDataDate(Object date) {
    return 'بيانات الخريطة من $date';
  }

  @override
  String get offlineMapsUpdateAvailable => 'يتوفر إصدار جديد';

  @override
  String get offlineMapsDownload => 'تنزيل';

  @override
  String get offlineMapsUpdate => 'تحديث';

  @override
  String get offlineMapsResume => 'متابعة';

  @override
  String get offlineMapsStop => 'إيقاف';

  @override
  String get offlineMapsDelete => 'حذف';

  @override
  String offlineMapsDeleteTitle(Object name) {
    return 'حذف خريطة $name؟';
  }

  @override
  String get offlineMapsDeleteBody =>
      'ستختفي الشوارع من الخريطة حتى تعيد تنزيلها.';

  @override
  String offlineMapsSizeMb(Object value) {
    return '$value ميغابايت';
  }

  @override
  String offlineMapsSizeGb(Object value) {
    return '$value غيغابايت';
  }

  @override
  String offlineMapsProgress(Object received, Object total) {
    return '$received من $total';
  }

  @override
  String offlineMapsPaused(Object received, Object total) {
    return 'متوقف عند $received من $total';
  }

  @override
  String get offlineMapsStageStyle => 'جارٍ تجهيز نمط الخريطة…';

  @override
  String get offlineMapsStageTiles => 'جارٍ تنزيل الخريطة…';

  @override
  String get offlineMapsStageVerifying => 'جارٍ التحقق من الملف…';

  @override
  String get offlineMapsStageInstalling => 'جارٍ تثبيت الخريطة…';

  @override
  String offlineMapsConfirmTitle(Object name) {
    return 'تنزيل خريطة $name';
  }

  @override
  String offlineMapsConfirmBody(Object size) {
    return 'حجم الملف $size. تأكد من توفر مساحة فارغة على الهاتف تعادل ضعفي حجم الملف أثناء التحديث.';
  }

  @override
  String get offlineMapsNeedsWifi =>
      'أنت غير متصل بشبكة Wi-Fi. هل تريد تنزيلها باستخدام بيانات الهاتف؟';

  @override
  String get offlineMapsUseData => 'التنزيل عبر بيانات الهاتف';

  @override
  String get offlineMapsOffline =>
      'لا يوجد اتصال بالإنترنت. الخرائط المُنزّلة متاحة، لكن التنزيل يتطلب الاتصال بالإنترنت.';

  @override
  String get offlineMapsBusy =>
      'توجد خريطة قيد التنزيل حالياً. يُرجى الانتظار حتى اكتمال التنزيل.';

  @override
  String get offlineMapsEmpty => 'لا توجد خرائط منشورة حتى الآن.';

  @override
  String get offlineMapsForbidden => 'لا يملك حسابك صلاحية الوصول إلى الخرائط.';

  @override
  String get offlineMapsLoadFailed => 'تعذّر جلب قائمة الخرائط.';

  @override
  String get offlineMapsErrorInterrupted =>
      'انقطع التنزيل. اضغط على «متابعة» لاستئنافه من الموضع الذي توقف عنده.';

  @override
  String get offlineMapsErrorChecksum => 'الملف تالف وقد حُذف. أعد تنزيله.';

  @override
  String get offlineMapsErrorNoSpace => 'لا توجد مساحة تخزين كافية على الهاتف.';

  @override
  String get offlineMapsErrorFormat =>
      'لا يستطيع هذا الإصدار من التطبيق قراءة الخريطة المنشورة. يُرجى تحديث التطبيق.';

  @override
  String get offlineMapsErrorNoStyle =>
      'لم يُنشر نمط الخريطة على الخادم بعد. حاول مرة أخرى لاحقاً.';

  @override
  String get offlineMapsErrorNotPublished => 'لم تعد هذه الخريطة منشورة.';

  @override
  String get offlineMapsNoMapPrompt => 'لم تُنزّل خريطة الشوارع على الهاتف بعد';

  @override
  String get totpTitle => 'رمز تطبيق المصادقة';

  @override
  String get totpBody =>
      'افتح تطبيق المصادقة على هاتفك واكتب الرمز المكوّن من 6 أرقام الظاهر لحساب Eshara.';

  @override
  String get totpCodeLabel => 'رمز تطبيق المصادقة من 6 أرقام';

  @override
  String get totpLostPhone => 'فقدت هاتفي؟ استخدم رمز استرداد';

  @override
  String get totpUseApp => 'استخدم رمز تطبيق المصادقة';

  @override
  String get recoveryCodeLabel => 'رمز الاسترداد';

  @override
  String get recoveryCodeBody =>
      'اكتب أحد رموز الاسترداد التي حفظتها عند ربط التطبيق. كل رمز يعمل مرة واحدة.';

  @override
  String get codeErrorWrongTotp =>
      'الرمز غير صحيح أو سبق استخدامه. انتظر الرمز التالي في التطبيق وحاول مجدداً.';

  @override
  String get codeErrorWrongRecovery =>
      'رمز الاسترداد غير صحيح أو سبق استخدامه.';

  @override
  String codeAttemptsLeft(int count) {
    return 'المحاولات المتبقية: $count';
  }

  @override
  String codeErrorTotpLocked(String time) {
    return 'رموز خاطئة كثيرة. أُوقف الإدخال حتى الساعة $time.';
  }

  @override
  String get codeErrorRecoveryFormat =>
      'اكتب رمز الاسترداد كما حفظته (20 حرفاً على الأكثر).';

  @override
  String get codeErrorTotpUnreadable =>
      'تعذّرت قراءة إعداد تطبيق المصادقة لهذا الحساب. اطلب من مدير النظام إعادة ضبط التطبيق.';

  @override
  String get totpSetupTitle => 'ربط تطبيق المصادقة';

  @override
  String get totpSetupRequiredBody =>
      'حسابك يتطلب تطبيق مصادقة. امسح الرمز بتطبيق مثل Google Authenticator أو Microsoft Authenticator، وسيظهر الحساب فيه باسم Eshara.';

  @override
  String get totpSetupBody =>
      'امسح الرمز بتطبيق مصادقة مثل Google Authenticator أو Microsoft Authenticator، وسيظهر الحساب فيه باسم Eshara.';

  @override
  String get totpQrLabel => 'رمز QR لربط تطبيق المصادقة';

  @override
  String get totpOpenApp => 'افتح في تطبيق المصادقة';

  @override
  String get totpOpenAppHint =>
      'لا يمكن مسح الرمز بالهاتف نفسه، فافتح التطبيق مباشرة من هنا.';

  @override
  String get totpNoApp =>
      'لم نجد تطبيق مصادقة على هذا الهاتف. ثبّت واحداً أو اكتب المفتاح يدوياً.';

  @override
  String get totpManualKey => 'أو اكتب هذا المفتاح يدوياً في التطبيق';

  @override
  String get copyAction => 'نسخ';

  @override
  String get copiedMessage => 'تم النسخ';

  @override
  String totpSetupExpiresIn(String time) {
    return 'تنتهي مهلة الربط بعد $time';
  }

  @override
  String get totpSetupExpired =>
      'انتهت مهلة ربط التطبيق (10 دقائق). ابدأ من جديد.';

  @override
  String get totpRestart => 'ابدأ من جديد';

  @override
  String get totpSetupCodeLabel => 'اكتب أول رمز يظهر في التطبيق';

  @override
  String get totpConfirm => 'تأكيد الربط';

  @override
  String get recoveryCodesTitle => 'رموز الاسترداد';

  @override
  String get recoveryCodesWarning =>
      'تظهر هذه الرموز مرة واحدة فقط. احفظها في مكان آمن: إذا فقدت هاتفك تدخل بأحدها، وكل رمز يعمل مرة واحدة.';

  @override
  String get recoveryCodesCopy => 'نسخ الرموز';

  @override
  String get recoveryCodesSave => 'حفظ كملف نصي';

  @override
  String get recoveryCodesSaved => 'حفظتها في مكان آمن';

  @override
  String get recoveryCodesContinue => 'متابعة';

  @override
  String get recoveryCodesFileTitle =>
      'رموز الاسترداد لحساب Eshara. كل رمز يعمل مرة واحدة.';

  @override
  String get recoveryUsedTitle => 'دخلت برمز استرداد';

  @override
  String get recoveryUsedBody =>
      'إذا كان لديك هاتف جديد فاربطه بتطبيق المصادقة من إعدادات الأمان. وإذا نفدت رموزك، يعيد السوبر أدمن ضبط التطبيق لك.';

  @override
  String get recoveryUsedLink => 'ربط الهاتف الآن';

  @override
  String get later => 'لاحقاً';

  @override
  String get mfaTitle => 'تطبيق المصادقة';

  @override
  String get mfaOn => 'مفعّل';

  @override
  String get mfaOff => 'غير مفعّل';

  @override
  String mfaEnabledSince(String date) {
    return 'مفعّل منذ $date';
  }

  @override
  String get mfaOffBody =>
      'عند التفعيل يطلب الدخول رمزاً من تطبيق المصادقة على هاتفك.';

  @override
  String get mfaRequiredNote => 'دورك يتطلب تطبيق المصادقة، فلا يمكن إيقافه.';

  @override
  String mfaCodesLeft(int count) {
    return 'رموز الاسترداد المتبقية: $count';
  }

  @override
  String get mfaCodesLow =>
      'بقي لديك عدد قليل من رموز الاسترداد. أنشئ رموزاً جديدة.';

  @override
  String get mfaSetupPending => 'يوجد ربط بدأ ولم يُؤكَّد بعد.';

  @override
  String get mfaEnable => 'تفعيل تطبيق المصادقة';

  @override
  String get mfaChangePhone => 'ربط هاتف جديد';

  @override
  String get mfaNewCodes => 'رموز استرداد جديدة';

  @override
  String get mfaDisable => 'إيقاف تطبيق المصادقة';

  @override
  String get mfaLoadError => 'تعذّر تحميل حالة تطبيق المصادقة.';

  @override
  String get mfaEnableBody => 'اكتب كلمة المرور للمتابعة.';

  @override
  String get mfaChangePhoneBody =>
      'يبقى التطبيق الحالي يعمل حتى تؤكد الهاتف الجديد.';

  @override
  String get mfaNewCodesBody => 'الرموز القديمة تتوقف عن العمل فوراً.';

  @override
  String get mfaDisableBody => 'سيعود الدخول إلى كلمة المرور وحدها.';

  @override
  String get mfaContinue => 'متابعة';

  @override
  String get mfaEnabledDone => 'فُعّل تطبيق المصادقة.';

  @override
  String get mfaDisabledDone => 'أُوقف تطبيق المصادقة.';

  @override
  String get mfaCodesDone => 'أُنشئت رموز استرداد جديدة.';

  @override
  String mfaPasswordLocked(String time) {
    return 'محاولات خاطئة كثيرة لكلمة المرور. حاول مجدداً بعد الساعة $time.';
  }

  @override
  String get mfaStateChanged => 'تغيّرت حالة تطبيق المصادقة، فحدّثنا الصفحة.';

  @override
  String get sessionUnknownDevice => 'جهاز غير معروف';

  @override
  String sessionAppVersion(String version) {
    return 'التطبيق $version';
  }

  @override
  String get inboxMarkAllRead => 'تعليم الكل كمقروء';

  @override
  String get inboxAll => 'الكل';

  @override
  String inboxUnread(int count) {
    return 'غير المقروءة ($count)';
  }

  @override
  String get inboxEmpty => 'لا توجد إشعارات بعد';

  @override
  String get inboxNoUnread => 'لا توجد إشعارات غير مقروءة';

  @override
  String get deviceBatteryLabel => 'بطارية الجهاز';

  @override
  String get gsmLabel => 'إشارة GSM';

  @override
  String get supplyVoltageLabel => 'جهد المركبة';

  @override
  String percentValue(int value) {
    return '$value٪';
  }

  @override
  String voltValue(String value) {
    return '$value فولت';
  }
}
