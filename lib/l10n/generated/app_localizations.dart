import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @appName.
  ///
  /// In ar, this message translates to:
  /// **'إشارة'**
  String get appName;

  /// No description provided for @appTagline.
  ///
  /// In ar, this message translates to:
  /// **'أمان · تتبع · تشغيل'**
  String get appTagline;

  /// No description provided for @loading.
  ///
  /// In ar, this message translates to:
  /// **'جارٍ التحميل…'**
  String get loading;

  /// No description provided for @restoringSession.
  ///
  /// In ar, this message translates to:
  /// **'جارٍ استعادة جلستك…'**
  String get restoringSession;

  /// No description provided for @retry.
  ///
  /// In ar, this message translates to:
  /// **'إعادة المحاولة'**
  String get retry;

  /// No description provided for @cancel.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء'**
  String get cancel;

  /// No description provided for @back.
  ///
  /// In ar, this message translates to:
  /// **'رجوع'**
  String get back;

  /// No description provided for @otherLanguage.
  ///
  /// In ar, this message translates to:
  /// **'English'**
  String get otherLanguage;

  /// No description provided for @languageArabic.
  ///
  /// In ar, this message translates to:
  /// **'العربية'**
  String get languageArabic;

  /// No description provided for @languageEnglish.
  ///
  /// In ar, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @errorReference.
  ///
  /// In ar, this message translates to:
  /// **'المرجع: {reference}'**
  String errorReference(String reference);

  /// No description provided for @splashOfflineTitle.
  ///
  /// In ar, this message translates to:
  /// **'لا يوجد اتصال بالإنترنت'**
  String get splashOfflineTitle;

  /// No description provided for @splashOfflineBody.
  ///
  /// In ar, this message translates to:
  /// **'تحقق من اتصال الشبكة وحاول مرة أخرى. إذا كانت لديك جلسة محفوظة، فسنفتح أحدث البيانات المحفوظة.'**
  String get splashOfflineBody;

  /// No description provided for @splashOpenSaved.
  ///
  /// In ar, this message translates to:
  /// **'فتح آخر بيانات محفوظة'**
  String get splashOpenSaved;

  /// No description provided for @splashMaintenanceTitle.
  ///
  /// In ar, this message translates to:
  /// **'النظام تحت الصيانة'**
  String get splashMaintenanceTitle;

  /// No description provided for @splashMaintenanceBody.
  ///
  /// In ar, this message translates to:
  /// **'حاول مرة أخرى بعد قليل. ستظل التنبيهات الحرجة تصل إلى مركز المراقبة.'**
  String get splashMaintenanceBody;

  /// No description provided for @splashErrorTitle.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر فتح التطبيق'**
  String get splashErrorTitle;

  /// No description provided for @splashConfigError.
  ///
  /// In ar, this message translates to:
  /// **'إعدادات الاتصال بالخادم غير مكتملة في هذا الإصدار.'**
  String get splashConfigError;

  /// No description provided for @welcomeSkip.
  ///
  /// In ar, this message translates to:
  /// **'تخطي'**
  String get welcomeSkip;

  /// No description provided for @welcomeNext.
  ///
  /// In ar, this message translates to:
  /// **'التالي'**
  String get welcomeNext;

  /// No description provided for @welcomeStart.
  ///
  /// In ar, this message translates to:
  /// **'ابدأ'**
  String get welcomeStart;

  /// No description provided for @welcomeSlide1Title.
  ///
  /// In ar, this message translates to:
  /// **'تابع أسطولك لحظة بلحظة'**
  String get welcomeSlide1Title;

  /// No description provided for @welcomeSlide1Body.
  ///
  /// In ar, this message translates to:
  /// **'موقع كل مركبة وحالتها وسرعتها على الخريطة، مع تتبع الرحلات والمسارات.'**
  String get welcomeSlide1Body;

  /// No description provided for @welcomeSlide2Title.
  ///
  /// In ar, this message translates to:
  /// **'تنبيه فوري وقت الخطر'**
  String get welcomeSlide2Title;

  /// No description provided for @welcomeSlide2Body.
  ///
  /// In ar, this message translates to:
  /// **'سرقة، أو عبث بالجهاز، أو خروج من منطقة محددة، أو تجاوز للسرعة — يصلك تنبيه ويتخذ مركز المراقبة الإجراء اللازم.'**
  String get welcomeSlide2Body;

  /// No description provided for @welcomeSlide3Title.
  ///
  /// In ar, this message translates to:
  /// **'مركز مراقبة 24/7'**
  String get welcomeSlide3Title;

  /// No description provided for @welcomeSlide3Body.
  ///
  /// In ar, this message translates to:
  /// **'يتابع فريقنا الحوادث معك، ويمكنه إيقاف المركبة عن بُعد بعد الحصول على موافقتك.'**
  String get welcomeSlide3Body;

  /// No description provided for @loginTitle.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل الدخول'**
  String get loginTitle;

  /// No description provided for @loginSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'تابع مركباتك وتنبيهاتك من أي مكان.'**
  String get loginSubtitle;

  /// No description provided for @emailLabel.
  ///
  /// In ar, this message translates to:
  /// **'البريد الإلكتروني'**
  String get emailLabel;

  /// No description provided for @passwordLabel.
  ///
  /// In ar, this message translates to:
  /// **'كلمة المرور'**
  String get passwordLabel;

  /// No description provided for @showPassword.
  ///
  /// In ar, this message translates to:
  /// **'إظهار كلمة المرور'**
  String get showPassword;

  /// No description provided for @hidePassword.
  ///
  /// In ar, this message translates to:
  /// **'إخفاء كلمة المرور'**
  String get hidePassword;

  /// No description provided for @rememberMe.
  ///
  /// In ar, this message translates to:
  /// **'تذكرني'**
  String get rememberMe;

  /// No description provided for @forgotPasswordLink.
  ///
  /// In ar, this message translates to:
  /// **'نسيت كلمة المرور؟'**
  String get forgotPasswordLink;

  /// No description provided for @signInButton.
  ///
  /// In ar, this message translates to:
  /// **'دخول'**
  String get signInButton;

  /// No description provided for @monitoringCenter.
  ///
  /// In ar, this message translates to:
  /// **'مركز المراقبة 24/7'**
  String get monitoringCenter;

  /// No description provided for @emailRequired.
  ///
  /// In ar, this message translates to:
  /// **'أدخل بريدك الإلكتروني.'**
  String get emailRequired;

  /// No description provided for @emailInvalid.
  ///
  /// In ar, this message translates to:
  /// **'صيغة البريد غير صحيحة'**
  String get emailInvalid;

  /// No description provided for @passwordRequired.
  ///
  /// In ar, this message translates to:
  /// **'أدخل كلمة المرور.'**
  String get passwordRequired;

  /// No description provided for @loginErrorInvalid.
  ///
  /// In ar, this message translates to:
  /// **'البريد أو كلمة المرور غير صحيحة.'**
  String get loginErrorInvalid;

  /// No description provided for @loginErrorDisabled.
  ///
  /// In ar, this message translates to:
  /// **'هذا الحساب معطّل. يُرجى التواصل مع مدير الشركة.'**
  String get loginErrorDisabled;

  /// No description provided for @loginErrorLocked.
  ///
  /// In ar, this message translates to:
  /// **'تم قفل الحساب مؤقتاً بعد محاولات تسجيل دخول فاشلة. حاول مرة أخرى بعد قليل.'**
  String get loginErrorLocked;

  /// No description provided for @loginErrorOffline.
  ///
  /// In ar, this message translates to:
  /// **'لا يوجد اتصال بالإنترنت. تأكد من الشبكة وحاول مرة أخرى.'**
  String get loginErrorOffline;

  /// No description provided for @loginErrorRoleNotAllowed.
  ///
  /// In ar, this message translates to:
  /// **'تطبيق الهاتف مخصص لمدير الشركة ومدير الأسطول فقط. يُرجى استخدام منصة الويب.'**
  String get loginErrorRoleNotAllowed;

  /// No description provided for @loginErrorNoCompany.
  ///
  /// In ar, this message translates to:
  /// **'لم يُربط حسابك بشركة بعد. يُرجى التواصل مع مدير الشركة.'**
  String get loginErrorNoCompany;

  /// No description provided for @loginErrorActivation.
  ///
  /// In ar, this message translates to:
  /// **'يحتاج حسابك إلى التفعيل. يُرجى تفعيله أولاً من منصة الويب.'**
  String get loginErrorActivation;

  /// No description provided for @loginErrorRateLimited.
  ///
  /// In ar, this message translates to:
  /// **'عدد المحاولات كبير. حاول مرة أخرى بعد قليل.'**
  String get loginErrorRateLimited;

  /// No description provided for @loginErrorMaintenance.
  ///
  /// In ar, this message translates to:
  /// **'النظام قيد الصيانة. حاول مرة أخرى بعد قليل.'**
  String get loginErrorMaintenance;

  /// No description provided for @loginErrorGeneric.
  ///
  /// In ar, this message translates to:
  /// **'حدث خطأ. حاول مرة أخرى.'**
  String get loginErrorGeneric;

  /// No description provided for @forgotTitle.
  ///
  /// In ar, this message translates to:
  /// **'نسيت كلمة المرور'**
  String get forgotTitle;

  /// No description provided for @forgotBody.
  ///
  /// In ar, this message translates to:
  /// **'أدخل بريدك الإلكتروني وسنرسل إليك رمزاً مكوّناً من 6 أرقام لتعيين كلمة مرور جديدة. صلاحية الرمز 15 دقيقة.'**
  String get forgotBody;

  /// No description provided for @forgotSend.
  ///
  /// In ar, this message translates to:
  /// **'إرسال الرمز'**
  String get forgotSend;

  /// No description provided for @forgotSending.
  ///
  /// In ar, this message translates to:
  /// **'جارٍ الإرسال…'**
  String get forgotSending;

  /// No description provided for @forgotSentTitle.
  ///
  /// In ar, this message translates to:
  /// **'تحقق من بريدك الإلكتروني'**
  String get forgotSentTitle;

  /// No description provided for @forgotSentBody.
  ///
  /// In ar, this message translates to:
  /// **'إذا كان البريد الإلكتروني مسجلاً لدينا، فسيصلك الرمز خلال دقائق. يُرجى التحقق أيضاً من مجلد الرسائل غير المرغوب فيها.'**
  String get forgotSentBody;

  /// No description provided for @forgotResendIn.
  ///
  /// In ar, this message translates to:
  /// **'إعادة الإرسال بعد {time}'**
  String forgotResendIn(String time);

  /// No description provided for @forgotResend.
  ///
  /// In ar, this message translates to:
  /// **'إعادة الإرسال'**
  String get forgotResend;

  /// No description provided for @forgotBackToLogin.
  ///
  /// In ar, this message translates to:
  /// **'العودة إلى تسجيل الدخول'**
  String get forgotBackToLogin;

  /// No description provided for @forgotRateLimited.
  ///
  /// In ar, this message translates to:
  /// **'لقد طلبت عدداً كبيراً من الرموز. حاول مرة أخرى بعد قليل.'**
  String get forgotRateLimited;

  /// No description provided for @resetCodeLabel.
  ///
  /// In ar, this message translates to:
  /// **'الرمز'**
  String get resetCodeLabel;

  /// No description provided for @resetCodeInvalid.
  ///
  /// In ar, this message translates to:
  /// **'يجب أن يتكوّن الرمز من 6 أرقام.'**
  String get resetCodeInvalid;

  /// No description provided for @newPasswordLabel.
  ///
  /// In ar, this message translates to:
  /// **'كلمة المرور الجديدة'**
  String get newPasswordLabel;

  /// No description provided for @confirmPasswordLabel.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد كلمة المرور'**
  String get confirmPasswordLabel;

  /// No description provided for @passwordLength.
  ///
  /// In ar, this message translates to:
  /// **'يجب أن يتراوح طول كلمة المرور بين 8 و64 حرفاً.'**
  String get passwordLength;

  /// No description provided for @passwordMismatch.
  ///
  /// In ar, this message translates to:
  /// **'كلمتا المرور غير متطابقتين.'**
  String get passwordMismatch;

  /// No description provided for @resetSubmit.
  ///
  /// In ar, this message translates to:
  /// **'تعيين كلمة المرور'**
  String get resetSubmit;

  /// No description provided for @resetDone.
  ///
  /// In ar, this message translates to:
  /// **'تم تغيير كلمة المرور. ادخل بكلمة المرور الجديدة.'**
  String get resetDone;

  /// No description provided for @resetCodeWrong.
  ///
  /// In ar, this message translates to:
  /// **'الرمز غير صحيح أو انتهت صلاحيته. اطلب رمزاً جديداً.'**
  String get resetCodeWrong;

  /// No description provided for @sessionEndedTitle.
  ///
  /// In ar, this message translates to:
  /// **'تم تسجيل خروجك'**
  String get sessionEndedTitle;

  /// No description provided for @sessionEndedBody.
  ///
  /// In ar, this message translates to:
  /// **'انتهت الجلسة لحماية حسابك. سجّل الدخول مجدداً للمتابعة.'**
  String get sessionEndedBody;

  /// No description provided for @sessionRevokedTitle.
  ///
  /// In ar, this message translates to:
  /// **'تم تسجيل خروجك من جهاز آخر'**
  String get sessionRevokedTitle;

  /// No description provided for @sessionRevokedBody.
  ///
  /// In ar, this message translates to:
  /// **'أنهى أحدهم (أنت أو مدير النظام) هذه الجلسة. إذا لم تكن أنت، فغيّر كلمة المرور.'**
  String get sessionRevokedBody;

  /// No description provided for @sessionDisabledTitle.
  ///
  /// In ar, this message translates to:
  /// **'الحساب معطّل'**
  String get sessionDisabledTitle;

  /// No description provided for @sessionDisabledBody.
  ///
  /// In ar, this message translates to:
  /// **'تواصل مع مدير شركتك لإعادة التفعيل.'**
  String get sessionDisabledBody;

  /// No description provided for @sessionCompanyTitle.
  ///
  /// In ar, this message translates to:
  /// **'اشتراك الشركة معلّق'**
  String get sessionCompanyTitle;

  /// No description provided for @sessionCompanyBody.
  ///
  /// In ar, this message translates to:
  /// **'يُرجى التواصل مع مدير الشركة أو فريق الدعم لإعادة التفعيل.'**
  String get sessionCompanyBody;

  /// No description provided for @sessionPasswordTitle.
  ///
  /// In ar, this message translates to:
  /// **'تم تغيير كلمة المرور'**
  String get sessionPasswordTitle;

  /// No description provided for @sessionPasswordBody.
  ///
  /// In ar, this message translates to:
  /// **'انتهت صلاحية الجلسات بعد تغيير كلمة المرور. سجّل الدخول باستخدام كلمة المرور الجديدة.'**
  String get sessionPasswordBody;

  /// No description provided for @signInAgain.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل الدخول'**
  String get signInAgain;

  /// No description provided for @logoutTitle.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل الخروج؟'**
  String get logoutTitle;

  /// No description provided for @logoutBody.
  ///
  /// In ar, this message translates to:
  /// **'ستنتهي جلستك على هذا الجهاز، وكذلك على أي جهاز آخر سجّل الدخول باستخدام الحساب نفسه.'**
  String get logoutBody;

  /// No description provided for @logoutConfirm.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل الخروج'**
  String get logoutConfirm;

  /// No description provided for @navHome.
  ///
  /// In ar, this message translates to:
  /// **'الرئيسية'**
  String get navHome;

  /// No description provided for @navMap.
  ///
  /// In ar, this message translates to:
  /// **'الخريطة'**
  String get navMap;

  /// No description provided for @navVehicles.
  ///
  /// In ar, this message translates to:
  /// **'المركبات'**
  String get navVehicles;

  /// No description provided for @navAlerts.
  ///
  /// In ar, this message translates to:
  /// **'التنبيهات'**
  String get navAlerts;

  /// No description provided for @navMore.
  ///
  /// In ar, this message translates to:
  /// **'المزيد'**
  String get navMore;

  /// No description provided for @homeGreeting.
  ///
  /// In ar, this message translates to:
  /// **'مرحباً، {name}'**
  String homeGreeting(String name);

  /// No description provided for @homeGreetingNoName.
  ///
  /// In ar, this message translates to:
  /// **'مرحباً'**
  String get homeGreetingNoName;

  /// No description provided for @notificationsLabel.
  ///
  /// In ar, this message translates to:
  /// **'الإشعارات، {count} جديدة'**
  String notificationsLabel(int count);

  /// No description provided for @theftActive.
  ///
  /// In ar, this message translates to:
  /// **'وضع السرقة نشط'**
  String get theftActive;

  /// No description provided for @incidentOpen.
  ///
  /// In ar, this message translates to:
  /// **'حادث مفتوح'**
  String get incidentOpen;

  /// No description provided for @incidentStatusLine.
  ///
  /// In ar, this message translates to:
  /// **'الحادث: {status}'**
  String incidentStatusLine(String status);

  /// No description provided for @incidentStatusNew.
  ///
  /// In ar, this message translates to:
  /// **'جديد'**
  String get incidentStatusNew;

  /// No description provided for @incidentStatusAcknowledged.
  ///
  /// In ar, this message translates to:
  /// **'قيد المعالجة'**
  String get incidentStatusAcknowledged;

  /// No description provided for @incidentStatusInProgress.
  ///
  /// In ar, this message translates to:
  /// **'قيد المعالجة'**
  String get incidentStatusInProgress;

  /// No description provided for @incidentStatusActionPending.
  ///
  /// In ar, this message translates to:
  /// **'قيد المعالجة'**
  String get incidentStatusActionPending;

  /// No description provided for @incidentStatusEscalated.
  ///
  /// In ar, this message translates to:
  /// **'تم التصعيد'**
  String get incidentStatusEscalated;

  /// No description provided for @incidentStatusResolved.
  ///
  /// In ar, this message translates to:
  /// **'تم الحل'**
  String get incidentStatusResolved;

  /// No description provided for @incidentStatusClosed.
  ///
  /// In ar, this message translates to:
  /// **'مغلق'**
  String get incidentStatusClosed;

  /// No description provided for @incidentStatusFalsePositive.
  ///
  /// In ar, this message translates to:
  /// **'إنذار كاذب'**
  String get incidentStatusFalsePositive;

  /// No description provided for @incidentStatusUnknown.
  ///
  /// In ar, this message translates to:
  /// **'غير معروف'**
  String get incidentStatusUnknown;

  /// No description provided for @agoMinutes.
  ///
  /// In ar, this message translates to:
  /// **'منذ {count} د'**
  String agoMinutes(int count);

  /// No description provided for @agoHours.
  ///
  /// In ar, this message translates to:
  /// **'منذ {count} س'**
  String agoHours(int count);

  /// No description provided for @agoDays.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =1{منذ يوم} =2{منذ يومين} few{منذ {count} أيام} many{منذ {count} يوماً} other{منذ {count} يوم}}'**
  String agoDays(int count);

  /// No description provided for @agoNow.
  ///
  /// In ar, this message translates to:
  /// **'الآن'**
  String get agoNow;

  /// No description provided for @yesterday.
  ///
  /// In ar, this message translates to:
  /// **'أمس'**
  String get yesterday;

  /// No description provided for @statusAll.
  ///
  /// In ar, this message translates to:
  /// **'الكل'**
  String get statusAll;

  /// No description provided for @statusMoving.
  ///
  /// In ar, this message translates to:
  /// **'متحركة'**
  String get statusMoving;

  /// No description provided for @statusStopped.
  ///
  /// In ar, this message translates to:
  /// **'متوقفة'**
  String get statusStopped;

  /// No description provided for @statusIdle.
  ///
  /// In ar, this message translates to:
  /// **'في وضع الخمول'**
  String get statusIdle;

  /// No description provided for @statusOffline.
  ///
  /// In ar, this message translates to:
  /// **'غير متصلة'**
  String get statusOffline;

  /// No description provided for @statusAlert.
  ///
  /// In ar, this message translates to:
  /// **'إنذار'**
  String get statusAlert;

  /// No description provided for @latestAlerts.
  ///
  /// In ar, this message translates to:
  /// **'آخر التنبيهات المهمة'**
  String get latestAlerts;

  /// No description provided for @seeAll.
  ///
  /// In ar, this message translates to:
  /// **'الكل'**
  String get seeAll;

  /// No description provided for @needsAttention.
  ///
  /// In ar, this message translates to:
  /// **'يتطلب الانتباه'**
  String get needsAttention;

  /// No description provided for @contactMonitoring.
  ///
  /// In ar, this message translates to:
  /// **'تواصل مع مركز المراقبة'**
  String get contactMonitoring;

  /// No description provided for @severityLow.
  ///
  /// In ar, this message translates to:
  /// **'منخفضة'**
  String get severityLow;

  /// No description provided for @severityMedium.
  ///
  /// In ar, this message translates to:
  /// **'متوسطة'**
  String get severityMedium;

  /// No description provided for @severityHigh.
  ///
  /// In ar, this message translates to:
  /// **'عالية'**
  String get severityHigh;

  /// No description provided for @severityCritical.
  ///
  /// In ar, this message translates to:
  /// **'حرجة'**
  String get severityCritical;

  /// No description provided for @maintenanceOverdueKm.
  ///
  /// In ar, this message translates to:
  /// **'متأخرة بمقدار {km} كم'**
  String maintenanceOverdueKm(String km);

  /// No description provided for @maintenanceOverdueDays.
  ///
  /// In ar, this message translates to:
  /// **'{days, plural, =0{متأخرة منذ اليوم} =1{متأخرة منذ يوم} =2{متأخرة منذ يومين} few{متأخرة منذ {days} أيام} many{متأخرة منذ {days} يوماً} other{متأخرة منذ {days} يوم}}'**
  String maintenanceOverdueDays(int days);

  /// No description provided for @maintenanceDueKm.
  ///
  /// In ar, this message translates to:
  /// **'تستحق بعد {km} كم'**
  String maintenanceDueKm(String km);

  /// No description provided for @maintenanceDueDays.
  ///
  /// In ar, this message translates to:
  /// **'{days, plural, =0{تستحق اليوم} =1{تستحق بعد يوم} =2{تستحق بعد يومين} few{تستحق بعد {days} أيام} many{تستحق بعد {days} يوماً} other{تستحق بعد {days} يوم}}'**
  String maintenanceDueDays(int days);

  /// No description provided for @badgeOverdue.
  ///
  /// In ar, this message translates to:
  /// **'متأخرة'**
  String get badgeOverdue;

  /// No description provided for @badgeDueSoon.
  ///
  /// In ar, this message translates to:
  /// **'قريباً'**
  String get badgeDueSoon;

  /// No description provided for @documentExpires.
  ///
  /// In ar, this message translates to:
  /// **'تنتهي صلاحيته في {date}'**
  String documentExpires(String date);

  /// No description provided for @daysCount.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =0{اليوم} =1{يوم واحد} =2{يومان} few{{count} أيام} many{{count} يوماً} other{{count} يوم}}'**
  String daysCount(int count);

  /// No description provided for @documentInsurance.
  ///
  /// In ar, this message translates to:
  /// **'تأمين'**
  String get documentInsurance;

  /// No description provided for @documentRegistration.
  ///
  /// In ar, this message translates to:
  /// **'وثيقة تسجيل'**
  String get documentRegistration;

  /// No description provided for @documentLicense.
  ///
  /// In ar, this message translates to:
  /// **'رخصة'**
  String get documentLicense;

  /// No description provided for @documentGeneric.
  ///
  /// In ar, this message translates to:
  /// **'وثيقة'**
  String get documentGeneric;

  /// No description provided for @maintenancePreventive.
  ///
  /// In ar, this message translates to:
  /// **'صيانة وقائية'**
  String get maintenancePreventive;

  /// No description provided for @maintenanceCorrective.
  ///
  /// In ar, this message translates to:
  /// **'صيانة تصحيحية'**
  String get maintenanceCorrective;

  /// No description provided for @maintenanceInspection.
  ///
  /// In ar, this message translates to:
  /// **'فحص'**
  String get maintenanceInspection;

  /// No description provided for @maintenanceTires.
  ///
  /// In ar, this message translates to:
  /// **'إطارات'**
  String get maintenanceTires;

  /// No description provided for @maintenanceOilChange.
  ///
  /// In ar, this message translates to:
  /// **'تبديل زيت المحرك'**
  String get maintenanceOilChange;

  /// No description provided for @maintenanceBodywork.
  ///
  /// In ar, this message translates to:
  /// **'هيكل وطلاء'**
  String get maintenanceBodywork;

  /// No description provided for @maintenanceOther.
  ///
  /// In ar, this message translates to:
  /// **'صيانة'**
  String get maintenanceOther;

  /// No description provided for @allClearTitle.
  ///
  /// In ar, this message translates to:
  /// **'كل شيء على ما يرام'**
  String get allClearTitle;

  /// No description provided for @allClearBody.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد تنبيهات مهمة أو عناصر تتطلب الانتباه حالياً.'**
  String get allClearBody;

  /// No description provided for @offlineBanner.
  ///
  /// In ar, this message translates to:
  /// **'لا يوجد اتصال — آخر تحديث {time}'**
  String offlineBanner(String time);

  /// No description provided for @offlineBannerNoTime.
  ///
  /// In ar, this message translates to:
  /// **'لا يوجد اتصال'**
  String get offlineBannerNoTime;

  /// No description provided for @staleBanner.
  ///
  /// In ar, this message translates to:
  /// **'البيانات قديمة — آخر تحديث {time}'**
  String staleBanner(String time);

  /// No description provided for @homeLoadError.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر تحديث البيانات. نعرض أحدث البيانات المحفوظة.'**
  String get homeLoadError;

  /// No description provided for @homeLoadErrorNoCache.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر جلب البيانات.'**
  String get homeLoadErrorNoCache;

  /// No description provided for @callMonitoring.
  ///
  /// In ar, this message translates to:
  /// **'الاتصال بمركز المراقبة'**
  String get callMonitoring;

  /// No description provided for @noMonitoringPhone.
  ///
  /// In ar, this message translates to:
  /// **'رقم مركز المراقبة غير متوفر في هذا الإصدار.'**
  String get noMonitoringPhone;

  /// No description provided for @moreTitle.
  ///
  /// In ar, this message translates to:
  /// **'المزيد'**
  String get moreTitle;

  /// No description provided for @moreIncidents.
  ///
  /// In ar, this message translates to:
  /// **'الحوادث'**
  String get moreIncidents;

  /// No description provided for @moreIncidentsOpen.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =0{لا توجد حوادث مفتوحة} =1{حادث مفتوح واحد} =2{حادثان مفتوحان} few{{count} حوادث مفتوحة} many{{count} حادثاً مفتوحاً} other{{count} حادث مفتوح}}'**
  String moreIncidentsOpen(int count);

  /// No description provided for @moreMaintenance.
  ///
  /// In ar, this message translates to:
  /// **'الصيانة والتذكيرات'**
  String get moreMaintenance;

  /// No description provided for @moreMaintenanceOverdue.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =0{لا توجد صيانة متأخرة} =1{حالة صيانة متأخرة واحدة} =2{حالتا صيانة متأخرتان} few{{count} حالات صيانة متأخرة} many{{count} حالة صيانة متأخرة} other{{count} حالة صيانة متأخرة}}'**
  String moreMaintenanceOverdue(int count);

  /// No description provided for @moreNotifications.
  ///
  /// In ar, this message translates to:
  /// **'الإشعارات'**
  String get moreNotifications;

  /// No description provided for @moreProfile.
  ///
  /// In ar, this message translates to:
  /// **'الملف الشخصي'**
  String get moreProfile;

  /// No description provided for @moreSettings.
  ///
  /// In ar, this message translates to:
  /// **'الإعدادات'**
  String get moreSettings;

  /// No description provided for @moreSettingsSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'اللغة، المظهر، الإشعارات، الأمان'**
  String get moreSettingsSubtitle;

  /// No description provided for @moreContact.
  ///
  /// In ar, this message translates to:
  /// **'التواصل مع المراقبة'**
  String get moreContact;

  /// No description provided for @moreAbout.
  ///
  /// In ar, this message translates to:
  /// **'حول التطبيق والدعم'**
  String get moreAbout;

  /// No description provided for @moreLogout.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل الخروج'**
  String get moreLogout;

  /// No description provided for @moreLanguage.
  ///
  /// In ar, this message translates to:
  /// **'اللغة'**
  String get moreLanguage;

  /// No description provided for @comingSoonTitle.
  ///
  /// In ar, this message translates to:
  /// **'قريباً'**
  String get comingSoonTitle;

  /// No description provided for @comingSoonBody.
  ///
  /// In ar, this message translates to:
  /// **'سيُتاح هذا القسم في المرحلة القادمة.'**
  String get comingSoonBody;

  /// No description provided for @verifyTitle.
  ///
  /// In ar, this message translates to:
  /// **'رمز التحقق'**
  String get verifyTitle;

  /// No description provided for @verifyBody.
  ///
  /// In ar, this message translates to:
  /// **'أرسلنا رمزاً مكوّناً من 6 أرقام إلى البريد الإلكتروني المسجل في الحساب {email}.'**
  String verifyBody(String email);

  /// No description provided for @verifyCodeLabel.
  ///
  /// In ar, this message translates to:
  /// **'رمز التحقق من 6 أرقام'**
  String get verifyCodeLabel;

  /// No description provided for @verifySubmit.
  ///
  /// In ar, this message translates to:
  /// **'تحقق'**
  String get verifySubmit;

  /// No description provided for @verifyVerifying.
  ///
  /// In ar, this message translates to:
  /// **'جارٍ التحقق…'**
  String get verifyVerifying;

  /// No description provided for @verifyExpiresIn.
  ///
  /// In ar, this message translates to:
  /// **'تنتهي صلاحية الرمز بعد {time}'**
  String verifyExpiresIn(String time);

  /// No description provided for @verifyExpired.
  ///
  /// In ar, this message translates to:
  /// **'انتهت صلاحية الرمز. اطلب رمزاً جديداً.'**
  String get verifyExpired;

  /// No description provided for @verifyResend.
  ///
  /// In ar, this message translates to:
  /// **'إرسال رمز جديد'**
  String get verifyResend;

  /// No description provided for @verifyBack.
  ///
  /// In ar, this message translates to:
  /// **'العودة إلى بيانات تسجيل الدخول'**
  String get verifyBack;

  /// No description provided for @codeErrorFormat.
  ///
  /// In ar, this message translates to:
  /// **'اكتب الرمز المكوّن من 6 أرقام.'**
  String get codeErrorFormat;

  /// No description provided for @codeErrorInvalid.
  ///
  /// In ar, this message translates to:
  /// **'الرمز غير صحيح أو منتهي الصلاحية أو سبق استخدامه. حاول مرة أخرى أو اطلب رمزاً جديداً.'**
  String get codeErrorInvalid;

  /// No description provided for @codeErrorRateLimited.
  ///
  /// In ar, this message translates to:
  /// **'لقد طلبت عدداً كبيراً من الرموز خلال ساعة واحدة. حاول مرة أخرى بعد قليل.'**
  String get codeErrorRateLimited;

  /// No description provided for @loginErrorNoEmail.
  ///
  /// In ar, this message translates to:
  /// **'لا يوجد بريد إلكتروني مرتبط بهذا الحساب لإرسال رمز التحقق. يُرجى التواصل مع مدير النظام.'**
  String get loginErrorNoEmail;

  /// No description provided for @agoSeconds.
  ///
  /// In ar, this message translates to:
  /// **'قبل {count} ث'**
  String agoSeconds(int count);

  /// No description provided for @agoMinutesShort.
  ///
  /// In ar, this message translates to:
  /// **'قبل {count} د'**
  String agoMinutesShort(int count);

  /// No description provided for @agoHoursShort.
  ///
  /// In ar, this message translates to:
  /// **'قبل {count} س'**
  String agoHoursShort(int count);

  /// No description provided for @agoDaysShort.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =1{قبل يوم} =2{قبل يومين} few{قبل {count} أيام} many{قبل {count} يوماً} other{قبل {count} يوم}}'**
  String agoDaysShort(int count);

  /// No description provided for @lastSeenAgo.
  ///
  /// In ar, this message translates to:
  /// **'آخر ظهور {ago}'**
  String lastSeenAgo(String ago);

  /// No description provided for @statusStolen.
  ///
  /// In ar, this message translates to:
  /// **'مسروقة'**
  String get statusStolen;

  /// No description provided for @unassignedDriver.
  ///
  /// In ar, this message translates to:
  /// **'غير مُعيّن'**
  String get unassignedDriver;

  /// No description provided for @speedValue.
  ///
  /// In ar, this message translates to:
  /// **'{speed} كم/س'**
  String speedValue(String speed);

  /// No description provided for @noValue.
  ///
  /// In ar, this message translates to:
  /// **'—'**
  String get noValue;

  /// No description provided for @vehiclesTitle.
  ///
  /// In ar, this message translates to:
  /// **'المركبات'**
  String get vehiclesTitle;

  /// No description provided for @vehiclesCount.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =0{لا توجد مركبات} =1{مركبة واحدة} =2{مركبتان} few{{count} مركبات} many{{count} مركبة} other{{count} مركبة}}'**
  String vehiclesCount(int count);

  /// No description provided for @vehiclesSearchHint.
  ///
  /// In ar, this message translates to:
  /// **'ابحث باللوحة أو الاسم'**
  String get vehiclesSearchHint;

  /// No description provided for @vehiclesEmptyTitle.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد مركبات حتى الآن'**
  String get vehiclesEmptyTitle;

  /// No description provided for @vehiclesEmptyBody.
  ///
  /// In ar, this message translates to:
  /// **'تتم الإضافة والتعديل من لوحة الويب.'**
  String get vehiclesEmptyBody;

  /// No description provided for @vehiclesNoResults.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد مركبات'**
  String get vehiclesNoResults;

  /// No description provided for @clearSearch.
  ///
  /// In ar, this message translates to:
  /// **'مسح البحث'**
  String get clearSearch;

  /// No description provided for @vehiclesTruncated.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, few{نعرض أول {count} مركبات.} many{نعرض أول {count} مركبة.} other{نعرض أول {count} مركبة.}}'**
  String vehiclesTruncated(int count);

  /// No description provided for @vehiclesLoadError.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر جلب المركبات.'**
  String get vehiclesLoadError;

  /// No description provided for @mapSearchHint.
  ///
  /// In ar, this message translates to:
  /// **'ابحث باستخدام رقم اللوحة أو الاسم'**
  String get mapSearchHint;

  /// No description provided for @mapFilterEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد مركبات بهذه الحالة'**
  String get mapFilterEmpty;

  /// No description provided for @mapNoPositions.
  ///
  /// In ar, this message translates to:
  /// **'لا تتوفر مواقع للمركبات حتى الآن.'**
  String get mapNoPositions;

  /// No description provided for @mapReconnecting.
  ///
  /// In ar, this message translates to:
  /// **'جارٍ إعادة الاتصال…'**
  String get mapReconnecting;

  /// No description provided for @speedLabel.
  ///
  /// In ar, this message translates to:
  /// **'السرعة'**
  String get speedLabel;

  /// No description provided for @ignitionLabel.
  ///
  /// In ar, this message translates to:
  /// **'الإشعال'**
  String get ignitionLabel;

  /// No description provided for @ignitionOn.
  ///
  /// In ar, this message translates to:
  /// **'قيد التشغيل'**
  String get ignitionOn;

  /// No description provided for @ignitionOff.
  ///
  /// In ar, this message translates to:
  /// **'مطفأ'**
  String get ignitionOff;

  /// No description provided for @lastUpdateLabel.
  ///
  /// In ar, this message translates to:
  /// **'آخر تحديث'**
  String get lastUpdateLabel;

  /// No description provided for @detailsButton.
  ///
  /// In ar, this message translates to:
  /// **'التفاصيل'**
  String get detailsButton;

  /// No description provided for @followButton.
  ///
  /// In ar, this message translates to:
  /// **'تتبّع'**
  String get followButton;

  /// No description provided for @closeCard.
  ///
  /// In ar, this message translates to:
  /// **'إغلاق'**
  String get closeCard;

  /// No description provided for @lastSeenLabel.
  ///
  /// In ar, this message translates to:
  /// **'آخر ظهور'**
  String get lastSeenLabel;

  /// No description provided for @gpsLabel.
  ///
  /// In ar, this message translates to:
  /// **'GPS'**
  String get gpsLabel;

  /// No description provided for @gpsStrong.
  ///
  /// In ar, this message translates to:
  /// **'قوية'**
  String get gpsStrong;

  /// No description provided for @gpsWeak.
  ///
  /// In ar, this message translates to:
  /// **'ضعيفة'**
  String get gpsWeak;

  /// No description provided for @gpsNone.
  ///
  /// In ar, this message translates to:
  /// **'غير متوفرة'**
  String get gpsNone;

  /// No description provided for @gpsSatellites.
  ///
  /// In ar, this message translates to:
  /// **'{quality} · {count, plural, =0{لا توجد أقمار} =1{قمر واحد} =2{قمران} few{{count} أقمار} many{{count} قمراً} other{{count} قمر}}'**
  String gpsSatellites(String quality, int count);

  /// No description provided for @odometerLabel.
  ///
  /// In ar, this message translates to:
  /// **'العداد'**
  String get odometerLabel;

  /// No description provided for @odometerValue.
  ///
  /// In ar, this message translates to:
  /// **'{km} كم'**
  String odometerValue(String km);

  /// No description provided for @driverLabel.
  ///
  /// In ar, this message translates to:
  /// **'السائق'**
  String get driverLabel;

  /// No description provided for @callDriver.
  ///
  /// In ar, this message translates to:
  /// **'اتصال بالسائق'**
  String get callDriver;

  /// No description provided for @deviceLabel.
  ///
  /// In ar, this message translates to:
  /// **'الجهاز'**
  String get deviceLabel;

  /// No description provided for @deviceOnline.
  ///
  /// In ar, this message translates to:
  /// **'متصل'**
  String get deviceOnline;

  /// No description provided for @deviceOffline.
  ///
  /// In ar, this message translates to:
  /// **'غير متصل'**
  String get deviceOffline;

  /// No description provided for @noDevice.
  ///
  /// In ar, this message translates to:
  /// **'لا يوجد جهاز مرتبط'**
  String get noDevice;

  /// No description provided for @noOpenIncident.
  ///
  /// In ar, this message translates to:
  /// **'لا يوجد حادث مفتوح لهذه المركبة'**
  String get noOpenIncident;

  /// No description provided for @linkTrips.
  ///
  /// In ar, this message translates to:
  /// **'الرحلات'**
  String get linkTrips;

  /// No description provided for @linkAlerts.
  ///
  /// In ar, this message translates to:
  /// **'التنبيهات'**
  String get linkAlerts;

  /// No description provided for @linkGeofences.
  ///
  /// In ar, this message translates to:
  /// **'المناطق'**
  String get linkGeofences;

  /// No description provided for @linkMonitoring.
  ///
  /// In ar, this message translates to:
  /// **'المراقبة'**
  String get linkMonitoring;

  /// No description provided for @vehicleOfflineNotice.
  ///
  /// In ar, this message translates to:
  /// **'المركبة غير متصلة — آخر ظهور {ago}'**
  String vehicleOfflineNotice(String ago);

  /// No description provided for @detailsLoadError.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر جلب بيانات المركبة.'**
  String get detailsLoadError;

  /// No description provided for @mapShowAll.
  ///
  /// In ar, this message translates to:
  /// **'عرض كل المركبات'**
  String get mapShowAll;

  /// No description provided for @alertsTitle.
  ///
  /// In ar, this message translates to:
  /// **'التنبيهات'**
  String get alertsTitle;

  /// No description provided for @markAllRead.
  ///
  /// In ar, this message translates to:
  /// **'تعليم الكل كمقروء'**
  String get markAllRead;

  /// No description provided for @tabAll.
  ///
  /// In ar, this message translates to:
  /// **'الكل'**
  String get tabAll;

  /// No description provided for @tabCritical.
  ///
  /// In ar, this message translates to:
  /// **'حرجة'**
  String get tabCritical;

  /// No description provided for @tabUnread.
  ///
  /// In ar, this message translates to:
  /// **'غير مقروءة'**
  String get tabUnread;

  /// No description provided for @today.
  ///
  /// In ar, this message translates to:
  /// **'اليوم'**
  String get today;

  /// No description provided for @alertsEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد تنبيهات'**
  String get alertsEmpty;

  /// No description provided for @alertsAllRead.
  ///
  /// In ar, this message translates to:
  /// **'تمت قراءة جميع التنبيهات'**
  String get alertsAllRead;

  /// No description provided for @alertsLoadError.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر جلب التنبيهات.'**
  String get alertsLoadError;

  /// No description provided for @alertStatusNew.
  ///
  /// In ar, this message translates to:
  /// **'جديد'**
  String get alertStatusNew;

  /// No description provided for @alertStatusAcknowledged.
  ///
  /// In ar, this message translates to:
  /// **'تم الاطلاع'**
  String get alertStatusAcknowledged;

  /// No description provided for @alertStatusIncident.
  ///
  /// In ar, this message translates to:
  /// **'مرتبط بحادث'**
  String get alertStatusIncident;

  /// No description provided for @alertStatusResolved.
  ///
  /// In ar, this message translates to:
  /// **'تم الحل'**
  String get alertStatusResolved;

  /// No description provided for @alertStatusCleared.
  ///
  /// In ar, this message translates to:
  /// **'زال · بحاجة إلى مراجعة'**
  String get alertStatusCleared;

  /// No description provided for @unreadLabel.
  ///
  /// In ar, this message translates to:
  /// **'غير مقروء'**
  String get unreadLabel;

  /// No description provided for @alertNotAvailable.
  ///
  /// In ar, this message translates to:
  /// **'التنبيه غير متاح'**
  String get alertNotAvailable;

  /// No description provided for @alertNotAvailableBody.
  ///
  /// In ar, this message translates to:
  /// **'قد يكون التنبيه تابعاً لشركة أخرى أو قد حُذف.'**
  String get alertNotAvailableBody;

  /// No description provided for @locationUnavailable.
  ///
  /// In ar, this message translates to:
  /// **'الموقع غير متوفر'**
  String get locationUnavailable;

  /// No description provided for @factVehicle.
  ///
  /// In ar, this message translates to:
  /// **'المركبة'**
  String get factVehicle;

  /// No description provided for @factDriver.
  ///
  /// In ar, this message translates to:
  /// **'السائق'**
  String get factDriver;

  /// No description provided for @factSpeedAtTime.
  ///
  /// In ar, this message translates to:
  /// **'السرعة حينها'**
  String get factSpeedAtTime;

  /// No description provided for @factRepeat.
  ///
  /// In ar, this message translates to:
  /// **'التكرار'**
  String get factRepeat;

  /// No description provided for @factStatus.
  ///
  /// In ar, this message translates to:
  /// **'الحالة'**
  String get factStatus;

  /// No description provided for @repeatValue.
  ///
  /// In ar, this message translates to:
  /// **'×{count}'**
  String repeatValue(int count);

  /// No description provided for @incidentNumber.
  ///
  /// In ar, this message translates to:
  /// **'الحادث {number}'**
  String incidentNumber(String number);

  /// No description provided for @openVehicle.
  ///
  /// In ar, this message translates to:
  /// **'فتح المركبة'**
  String get openVehicle;

  /// No description provided for @callMonitoringButton.
  ///
  /// In ar, this message translates to:
  /// **'اتصل بالمراقبة'**
  String get callMonitoringButton;

  /// No description provided for @alertsShowingCache.
  ///
  /// In ar, this message translates to:
  /// **'يتم عرض أحدث البيانات · {time}'**
  String alertsShowingCache(String time);

  /// No description provided for @tripsTitle.
  ///
  /// In ar, this message translates to:
  /// **'الرحلات'**
  String get tripsTitle;

  /// No description provided for @periodToday.
  ///
  /// In ar, this message translates to:
  /// **'اليوم'**
  String get periodToday;

  /// No description provided for @periodYesterday.
  ///
  /// In ar, this message translates to:
  /// **'أمس'**
  String get periodYesterday;

  /// No description provided for @periodWeek.
  ///
  /// In ar, this message translates to:
  /// **'7 أيام'**
  String get periodWeek;

  /// No description provided for @periodCustom.
  ///
  /// In ar, this message translates to:
  /// **'مخصص'**
  String get periodCustom;

  /// No description provided for @summaryTrips.
  ///
  /// In ar, this message translates to:
  /// **'الرحلات'**
  String get summaryTrips;

  /// No description provided for @summaryDistance.
  ///
  /// In ar, this message translates to:
  /// **'المسافة'**
  String get summaryDistance;

  /// No description provided for @summaryDriving.
  ///
  /// In ar, this message translates to:
  /// **'وقت القيادة'**
  String get summaryDriving;

  /// No description provided for @tripsEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد رحلات خلال هذه الفترة'**
  String get tripsEmpty;

  /// No description provided for @changePeriod.
  ///
  /// In ar, this message translates to:
  /// **'تغيير الفترة'**
  String get changePeriod;

  /// No description provided for @tripsLoadError.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر جلب الرحلات.'**
  String get tripsLoadError;

  /// No description provided for @tripStart.
  ///
  /// In ar, this message translates to:
  /// **'انطلاق'**
  String get tripStart;

  /// No description provided for @tripEnd.
  ///
  /// In ar, this message translates to:
  /// **'وصول'**
  String get tripEnd;

  /// No description provided for @distanceValue.
  ///
  /// In ar, this message translates to:
  /// **'{km} كم'**
  String distanceValue(String km);

  /// No description provided for @minutesValue.
  ///
  /// In ar, this message translates to:
  /// **'{minutes} د'**
  String minutesValue(int minutes);

  /// No description provided for @routeDistance.
  ///
  /// In ar, this message translates to:
  /// **'المسافة'**
  String get routeDistance;

  /// No description provided for @routeDuration.
  ///
  /// In ar, this message translates to:
  /// **'المدة'**
  String get routeDuration;

  /// No description provided for @routeMaxSpeed.
  ///
  /// In ar, this message translates to:
  /// **'أقصى سرعة'**
  String get routeMaxSpeed;

  /// No description provided for @routeStops.
  ///
  /// In ar, this message translates to:
  /// **'التوقفات'**
  String get routeStops;

  /// No description provided for @routeNeedsConnection.
  ///
  /// In ar, this message translates to:
  /// **'يتطلب عرض المسار اتصالاً بالإنترنت'**
  String get routeNeedsConnection;

  /// No description provided for @routeLoadError.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر جلب المسار.'**
  String get routeLoadError;

  /// No description provided for @routeNoPoints.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد نقاط مسجلة لهذه الرحلة.'**
  String get routeNoPoints;

  /// No description provided for @routeSimplified.
  ///
  /// In ar, this message translates to:
  /// **'المسار طويل، وقد عُرض بصورة مبسطة.'**
  String get routeSimplified;

  /// No description provided for @playLabel.
  ///
  /// In ar, this message translates to:
  /// **'تشغيل'**
  String get playLabel;

  /// No description provided for @pauseLabel.
  ///
  /// In ar, this message translates to:
  /// **'إيقاف'**
  String get pauseLabel;

  /// No description provided for @playbackSpeed.
  ///
  /// In ar, this message translates to:
  /// **'سرعة التشغيل ×{speed}'**
  String playbackSpeed(int speed);

  /// No description provided for @routeTitle.
  ///
  /// In ar, this message translates to:
  /// **'رحلة {number}'**
  String routeTitle(String number);

  /// No description provided for @drivingEventSpeeding.
  ///
  /// In ar, this message translates to:
  /// **'تجاوز السرعة'**
  String get drivingEventSpeeding;

  /// No description provided for @drivingEventBraking.
  ///
  /// In ar, this message translates to:
  /// **'فرملة قوية'**
  String get drivingEventBraking;

  /// No description provided for @drivingEventAcceleration.
  ///
  /// In ar, this message translates to:
  /// **'تسارع قوي'**
  String get drivingEventAcceleration;

  /// No description provided for @drivingEventCornering.
  ///
  /// In ar, this message translates to:
  /// **'انعطاف حاد'**
  String get drivingEventCornering;

  /// No description provided for @incidentsTitle.
  ///
  /// In ar, this message translates to:
  /// **'الحوادث'**
  String get incidentsTitle;

  /// No description provided for @incidentsTabAll.
  ///
  /// In ar, this message translates to:
  /// **'الكل'**
  String get incidentsTabAll;

  /// No description provided for @incidentsTabOpen.
  ///
  /// In ar, this message translates to:
  /// **'مفتوحة'**
  String get incidentsTabOpen;

  /// No description provided for @incidentsTabClosed.
  ///
  /// In ar, this message translates to:
  /// **'مغلقة'**
  String get incidentsTabClosed;

  /// No description provided for @incidentsSectionOpen.
  ///
  /// In ar, this message translates to:
  /// **'مفتوحة'**
  String get incidentsSectionOpen;

  /// No description provided for @incidentsSectionRecent.
  ///
  /// In ar, this message translates to:
  /// **'الأخيرة'**
  String get incidentsSectionRecent;

  /// No description provided for @incidentsEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد حوادث'**
  String get incidentsEmpty;

  /// No description provided for @incidentsEmptyBody.
  ///
  /// In ar, this message translates to:
  /// **'سيظهر هنا أي حادث يُفتح على إحدى مركباتك.'**
  String get incidentsEmptyBody;

  /// No description provided for @incidentsLoadError.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر التحميل'**
  String get incidentsLoadError;

  /// No description provided for @incidentTypeTheft.
  ///
  /// In ar, this message translates to:
  /// **'سرقة'**
  String get incidentTypeTheft;

  /// No description provided for @incidentResponsible.
  ///
  /// In ar, this message translates to:
  /// **'المسؤول'**
  String get incidentResponsible;

  /// No description provided for @awaitingClaim.
  ///
  /// In ar, this message translates to:
  /// **'بانتظار الاستلام'**
  String get awaitingClaim;

  /// No description provided for @monitoringCentre.
  ///
  /// In ar, this message translates to:
  /// **'مركز المراقبة'**
  String get monitoringCentre;

  /// No description provided for @progressTitle.
  ///
  /// In ar, this message translates to:
  /// **'مراحل المعالجة'**
  String get progressTitle;

  /// No description provided for @eventsTitle.
  ///
  /// In ar, this message translates to:
  /// **'أهم الأحداث'**
  String get eventsTitle;

  /// No description provided for @incidentClosedNotice.
  ///
  /// In ar, this message translates to:
  /// **'الحادث مغلق. يُرجى التواصل مع مركز المراقبة عند الحاجة إلى المساعدة.'**
  String get incidentClosedNotice;

  /// No description provided for @messagesUnavailable.
  ///
  /// In ar, this message translates to:
  /// **'المراسلة مع مركز المراقبة غير متاحة عبر التطبيق حالياً. يُرجى الاتصال بالمركز.'**
  String get messagesUnavailable;

  /// No description provided for @incidentNotAvailable.
  ///
  /// In ar, this message translates to:
  /// **'الحادث غير متاح'**
  String get incidentNotAvailable;

  /// No description provided for @eventCreated.
  ///
  /// In ar, this message translates to:
  /// **'تم فتح الحادث'**
  String get eventCreated;

  /// No description provided for @eventClaimed.
  ///
  /// In ar, this message translates to:
  /// **'استلمه مركز المراقبة'**
  String get eventClaimed;

  /// No description provided for @eventVerified.
  ///
  /// In ar, this message translates to:
  /// **'تم التحقق'**
  String get eventVerified;

  /// No description provided for @eventWorkStarted.
  ///
  /// In ar, this message translates to:
  /// **'بدأت المعالجة'**
  String get eventWorkStarted;

  /// No description provided for @eventEscalated.
  ///
  /// In ar, this message translates to:
  /// **'تصعيد'**
  String get eventEscalated;

  /// No description provided for @eventActionRequested.
  ///
  /// In ar, this message translates to:
  /// **'طُلب إجراء'**
  String get eventActionRequested;

  /// No description provided for @eventActionApproved.
  ///
  /// In ar, this message translates to:
  /// **'تمت الموافقة على الإجراء'**
  String get eventActionApproved;

  /// No description provided for @eventActionRejected.
  ///
  /// In ar, this message translates to:
  /// **'تم رفض الإجراء'**
  String get eventActionRejected;

  /// No description provided for @eventActionExecuted.
  ///
  /// In ar, this message translates to:
  /// **'تم تنفيذ الإجراء'**
  String get eventActionExecuted;

  /// No description provided for @eventResolved.
  ///
  /// In ar, this message translates to:
  /// **'تم حل الحادث'**
  String get eventResolved;

  /// No description provided for @eventClosed.
  ///
  /// In ar, this message translates to:
  /// **'تم إغلاق الحادث'**
  String get eventClosed;

  /// No description provided for @eventFalsePositive.
  ///
  /// In ar, this message translates to:
  /// **'إنذار كاذب'**
  String get eventFalsePositive;

  /// No description provided for @eventReopened.
  ///
  /// In ar, this message translates to:
  /// **'أُعيد فتح الحادث'**
  String get eventReopened;

  /// No description provided for @eventStatusChanged.
  ///
  /// In ar, this message translates to:
  /// **'تغيّرت الحالة'**
  String get eventStatusChanged;

  /// No description provided for @sensitiveActions.
  ///
  /// In ar, this message translates to:
  /// **'إجراءات حساسة (حسب صلاحيتك)'**
  String get sensitiveActions;

  /// No description provided for @sensitiveNote.
  ///
  /// In ar, this message translates to:
  /// **'تتطلب الإجراءات الحساسة إعادة إدخال كلمة المرور ومتابعة مركز المراقبة.'**
  String get sensitiveNote;

  /// No description provided for @theftReportButton.
  ///
  /// In ar, this message translates to:
  /// **'الإبلاغ عن سرقة (وضع السرقة)'**
  String get theftReportButton;

  /// No description provided for @theftActiveButton.
  ///
  /// In ar, this message translates to:
  /// **'وضع السرقة نشط'**
  String get theftActiveButton;

  /// No description provided for @theftSinceMinutes.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =0{مبلّغ عن سرقتها الآن} =1{مبلّغ عن سرقتها منذ دقيقة} =2{مبلّغ عن سرقتها منذ دقيقتين} few{مبلّغ عن سرقتها منذ {count} دقائق} many{مبلّغ عن سرقتها منذ {count} دقيقة} other{مبلّغ عن سرقتها منذ {count} دقيقة}}'**
  String theftSinceMinutes(int count);

  /// No description provided for @theftSinceHours.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =1{مبلّغ عن سرقتها منذ ساعة} =2{مبلّغ عن سرقتها منذ ساعتين} few{مبلّغ عن سرقتها منذ {count} ساعات} many{مبلّغ عن سرقتها منذ {count} ساعة} other{مبلّغ عن سرقتها منذ {count} ساعة}}'**
  String theftSinceHours(int count);

  /// No description provided for @theftSinceUnknown.
  ///
  /// In ar, this message translates to:
  /// **'مبلّغ عن سرقتها'**
  String get theftSinceUnknown;

  /// No description provided for @liveBadge.
  ///
  /// In ar, this message translates to:
  /// **'مباشر'**
  String get liveBadge;

  /// No description provided for @monitoringFollowing.
  ///
  /// In ar, this message translates to:
  /// **'مركز المراقبة يتابع الحالة'**
  String get monitoringFollowing;

  /// No description provided for @placeLabel.
  ///
  /// In ar, this message translates to:
  /// **'المكان'**
  String get placeLabel;

  /// No description provided for @placeUnknown.
  ///
  /// In ar, this message translates to:
  /// **'غير معروف'**
  String get placeUnknown;

  /// No description provided for @openIncidentButton.
  ///
  /// In ar, this message translates to:
  /// **'فتح الحادث'**
  String get openIncidentButton;

  /// No description provided for @cancelTheft.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء وضع السرقة'**
  String get cancelTheft;

  /// No description provided for @theftEnded.
  ///
  /// In ar, this message translates to:
  /// **'انتهى وضع السرقة.'**
  String get theftEnded;

  /// No description provided for @theftStep.
  ///
  /// In ar, this message translates to:
  /// **'الخطوة {step} من 3 · {plate}'**
  String theftStep(int step, String plate);

  /// No description provided for @theftIntro.
  ///
  /// In ar, this message translates to:
  /// **'يتابع مركز المراقبة المركبة لحظياً، ويُحدَّث موقعها بوتيرة أسرع.'**
  String get theftIntro;

  /// No description provided for @theftReasonTitle.
  ///
  /// In ar, this message translates to:
  /// **'ما الذي حدث؟'**
  String get theftReasonTitle;

  /// No description provided for @reasonNotInPlace.
  ///
  /// In ar, this message translates to:
  /// **'المركبة ليست في موقعها'**
  String get reasonNotInPlace;

  /// No description provided for @reasonDriverReported.
  ///
  /// In ar, this message translates to:
  /// **'السائق بلّغ'**
  String get reasonDriverReported;

  /// No description provided for @reasonSuspicious.
  ///
  /// In ar, this message translates to:
  /// **'حركة مشبوهة'**
  String get reasonSuspicious;

  /// No description provided for @reasonOther.
  ///
  /// In ar, this message translates to:
  /// **'سبب آخر'**
  String get reasonOther;

  /// No description provided for @theftDetails.
  ///
  /// In ar, this message translates to:
  /// **'تفاصيل'**
  String get theftDetails;

  /// No description provided for @theftDetailsRequired.
  ///
  /// In ar, this message translates to:
  /// **'أدخل 10 أحرف على الأقل.'**
  String get theftDetailsRequired;

  /// No description provided for @theftIncidentTitle.
  ///
  /// In ar, this message translates to:
  /// **'ربط الحادث'**
  String get theftIncidentTitle;

  /// No description provided for @theftNewIncident.
  ///
  /// In ar, this message translates to:
  /// **'فتح حادث سرقة جديد'**
  String get theftNewIncident;

  /// No description provided for @theftLinkIncident.
  ///
  /// In ar, this message translates to:
  /// **'ربط بحادث مفتوح'**
  String get theftLinkIncident;

  /// No description provided for @confirmIdentity.
  ///
  /// In ar, this message translates to:
  /// **'أكّد هويتك'**
  String get confirmIdentity;

  /// No description provided for @theftActivate.
  ///
  /// In ar, this message translates to:
  /// **'تفعيل وضع السرقة'**
  String get theftActivate;

  /// No description provided for @nextButton.
  ///
  /// In ar, this message translates to:
  /// **'التالي'**
  String get nextButton;

  /// No description provided for @pleaseWait.
  ///
  /// In ar, this message translates to:
  /// **'يرجى الانتظار…'**
  String get pleaseWait;

  /// No description provided for @wrongPassword.
  ///
  /// In ar, this message translates to:
  /// **'كلمة المرور غير صحيحة.'**
  String get wrongPassword;

  /// No description provided for @wrongPasswordLeft.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =1{كلمة المرور غير صحيحة. تبقّت لك محاولة واحدة.} =2{كلمة المرور غير صحيحة. تبقّت لك محاولتان.} few{كلمة المرور غير صحيحة. تبقّت لك {count} محاولات.} many{كلمة المرور غير صحيحة. تبقّت لك {count} محاولة.} other{كلمة المرور غير صحيحة. تبقّت لك {count} محاولة.}}'**
  String wrongPasswordLeft(int count);

  /// No description provided for @reauthLocked.
  ///
  /// In ar, this message translates to:
  /// **'تجاوزت عدد المحاولات المسموح به. يُرجى الاتصال بمركز المراقبة أو المحاولة مجدداً بعد قليل.'**
  String get reauthLocked;

  /// No description provided for @reauthFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر التحقق. حاول مرة أخرى.'**
  String get reauthFailed;

  /// No description provided for @theftOffline.
  ///
  /// In ar, this message translates to:
  /// **'يتطلب التفعيل اتصالاً بالإنترنت. يُرجى الاتصال بمركز المراقبة مباشرة.'**
  String get theftOffline;

  /// No description provided for @theftNotAllowed.
  ///
  /// In ar, this message translates to:
  /// **'ليست لديك صلاحية تنفيذ هذه العملية.'**
  String get theftNotAllowed;

  /// No description provided for @theftActivated.
  ///
  /// In ar, this message translates to:
  /// **'وضع السرقة مفعّل. بدأ مركز المراقبة بمتابعة المركبة.'**
  String get theftActivated;

  /// No description provided for @theftUncertain.
  ///
  /// In ar, this message translates to:
  /// **'لم نتلقَّ تأكيداً نهائياً. نتحقق من حالة المركبة قبل إجراء أي محاولة جديدة.'**
  String get theftUncertain;

  /// No description provided for @theftCancelTitle.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء وضع السرقة'**
  String get theftCancelTitle;

  /// No description provided for @endRecovered.
  ///
  /// In ar, this message translates to:
  /// **'تم استرداد المركبة'**
  String get endRecovered;

  /// No description provided for @endFalseReport.
  ///
  /// In ar, this message translates to:
  /// **'بلاغ غير صحيح'**
  String get endFalseReport;

  /// No description provided for @endOther.
  ///
  /// In ar, this message translates to:
  /// **'سبب آخر'**
  String get endOther;

  /// No description provided for @theftCancelled.
  ///
  /// In ar, this message translates to:
  /// **'تم إلغاء وضع السرقة. لا يزال الحادث قيد متابعة مركز المراقبة.'**
  String get theftCancelled;

  /// No description provided for @cancelNeedsConnection.
  ///
  /// In ar, this message translates to:
  /// **'يلزم الاتصال بالإنترنت لإلغاء الوضع'**
  String get cancelNeedsConnection;

  /// No description provided for @commandsTitle.
  ///
  /// In ar, this message translates to:
  /// **'أوامر المركبة'**
  String get commandsTitle;

  /// No description provided for @requestCommand.
  ///
  /// In ar, this message translates to:
  /// **'طلب أمر'**
  String get requestCommand;

  /// No description provided for @currentRequest.
  ///
  /// In ar, this message translates to:
  /// **'الطلب الحالي'**
  String get currentRequest;

  /// No description provided for @previousRequests.
  ///
  /// In ar, this message translates to:
  /// **'الطلبات السابقة'**
  String get previousRequests;

  /// No description provided for @commandsEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد أوامر'**
  String get commandsEmpty;

  /// No description provided for @commandsFooter.
  ///
  /// In ar, this message translates to:
  /// **'تتطلب الأوامر الحساسة موافقة مركز المراقبة، ولا تُنفّذ إلا بعد توقف المركبة.'**
  String get commandsFooter;

  /// No description provided for @cmdPendingApproval.
  ///
  /// In ar, this message translates to:
  /// **'بانتظار الموافقة'**
  String get cmdPendingApproval;

  /// No description provided for @cmdApproved.
  ///
  /// In ar, this message translates to:
  /// **'تمت الموافقة'**
  String get cmdApproved;

  /// No description provided for @cmdQueued.
  ///
  /// In ar, this message translates to:
  /// **'في قائمة الانتظار'**
  String get cmdQueued;

  /// No description provided for @cmdSent.
  ///
  /// In ar, this message translates to:
  /// **'تم الإرسال'**
  String get cmdSent;

  /// No description provided for @cmdAcknowledged.
  ///
  /// In ar, this message translates to:
  /// **'تم الاستلام'**
  String get cmdAcknowledged;

  /// No description provided for @cmdCompleted.
  ///
  /// In ar, this message translates to:
  /// **'تم التنفيذ'**
  String get cmdCompleted;

  /// No description provided for @cmdRejected.
  ///
  /// In ar, this message translates to:
  /// **'مرفوض'**
  String get cmdRejected;

  /// No description provided for @cmdFailed.
  ///
  /// In ar, this message translates to:
  /// **'فشل التنفيذ'**
  String get cmdFailed;

  /// No description provided for @cmdTimeout.
  ///
  /// In ar, this message translates to:
  /// **'انتهت المهلة الزمنية'**
  String get cmdTimeout;

  /// No description provided for @cmdCancelled.
  ///
  /// In ar, this message translates to:
  /// **'أُلغي'**
  String get cmdCancelled;

  /// No description provided for @cmdUnknown.
  ///
  /// In ar, this message translates to:
  /// **'غير معروف'**
  String get cmdUnknown;

  /// No description provided for @waitingStop.
  ///
  /// In ar, this message translates to:
  /// **'بانتظار توقف المركبة ({speed} كم/س)'**
  String waitingStop(String speed);

  /// No description provided for @commandStep.
  ///
  /// In ar, this message translates to:
  /// **'الخطوة {step} من {total} · {plate}'**
  String commandStep(int step, int total, String plate);

  /// No description provided for @chooseCommand.
  ///
  /// In ar, this message translates to:
  /// **'اختر الأمر'**
  String get chooseCommand;

  /// No description provided for @tagImmediate.
  ///
  /// In ar, this message translates to:
  /// **'فوري'**
  String get tagImmediate;

  /// No description provided for @tagNoApproval.
  ///
  /// In ar, this message translates to:
  /// **'دون موافقة'**
  String get tagNoApproval;

  /// No description provided for @tagSensitive.
  ///
  /// In ar, this message translates to:
  /// **'حساس'**
  String get tagSensitive;

  /// No description provided for @tagApproval.
  ///
  /// In ar, this message translates to:
  /// **'بموافقة مركز المراقبة'**
  String get tagApproval;

  /// No description provided for @tagWhenStopped.
  ///
  /// In ar, this message translates to:
  /// **'عند التوقف'**
  String get tagWhenStopped;

  /// No description provided for @openRequestExists.
  ///
  /// In ar, this message translates to:
  /// **'يوجد طلب قيد المتابعة'**
  String get openRequestExists;

  /// No description provided for @reasonAndWarnings.
  ///
  /// In ar, this message translates to:
  /// **'السبب والتحذيرات'**
  String get reasonAndWarnings;

  /// No description provided for @movingWarning.
  ///
  /// In ar, this message translates to:
  /// **'المركبة تتحرك. لن يُنفّذ الأمر إلا بعد توقفها.'**
  String get movingWarning;

  /// No description provided for @approvalWarning.
  ///
  /// In ar, this message translates to:
  /// **'يتطلب هذا الأمر موافقة مركز المراقبة.'**
  String get approvalWarning;

  /// No description provided for @speedNow.
  ///
  /// In ar, this message translates to:
  /// **'السرعة الآن'**
  String get speedNow;

  /// No description provided for @executionLabel.
  ///
  /// In ar, this message translates to:
  /// **'التنفيذ'**
  String get executionLabel;

  /// No description provided for @whenSpeedBelow.
  ///
  /// In ar, this message translates to:
  /// **'عندما تقل السرعة عن 5 كم/س'**
  String get whenSpeedBelow;

  /// No description provided for @immediately.
  ///
  /// In ar, this message translates to:
  /// **'فوراً'**
  String get immediately;

  /// No description provided for @reasonLabel.
  ///
  /// In ar, this message translates to:
  /// **'السبب'**
  String get reasonLabel;

  /// No description provided for @reasonHint.
  ///
  /// In ar, this message translates to:
  /// **'ما سبب طلب هذا الأمر؟'**
  String get reasonHint;

  /// No description provided for @reasonLength.
  ///
  /// In ar, this message translates to:
  /// **'يجب أن يتراوح طول السبب بين 10 و500 حرف'**
  String get reasonLength;

  /// No description provided for @sendRequest.
  ///
  /// In ar, this message translates to:
  /// **'إرسال الطلب'**
  String get sendRequest;

  /// No description provided for @commandSent.
  ///
  /// In ar, this message translates to:
  /// **'تم إرسال الطلب. يمكنك متابعة حالته من شاشة أوامر المركبة.'**
  String get commandSent;

  /// No description provided for @commandNeedsConnection.
  ///
  /// In ar, this message translates to:
  /// **'يلزم الاتصال بالإنترنت لإرسال الأمر'**
  String get commandNeedsConnection;

  /// No description provided for @commandNotSupported.
  ///
  /// In ar, this message translates to:
  /// **'جهاز المركبة لا يدعم هذا الأمر.'**
  String get commandNotSupported;

  /// No description provided for @commandNotAllowed.
  ///
  /// In ar, this message translates to:
  /// **'لا تسمح سياسة الشركة أو صلاحياتك بتنفيذ هذا الأمر.'**
  String get commandNotAllowed;

  /// No description provided for @commandRecentSignIn.
  ///
  /// In ar, this message translates to:
  /// **'يتطلب هذا الأمر تسجيل دخول حديثاً. سجّل الخروج ثم سجّل الدخول مجدداً.'**
  String get commandRecentSignIn;

  /// No description provided for @commandUncertain.
  ///
  /// In ar, this message translates to:
  /// **'لم نتلقَّ تأكيداً نهائياً. ربما أُرسل الطلب بالفعل. تحقق من القائمة قبل إرساله مرة أخرى.'**
  String get commandUncertain;

  /// No description provided for @resendSame.
  ///
  /// In ar, this message translates to:
  /// **'أعد إرسال الطلب نفسه'**
  String get resendSame;

  /// No description provided for @discardRequest.
  ///
  /// In ar, this message translates to:
  /// **'تجاهل'**
  String get discardRequest;

  /// No description provided for @noCommandsAvailable.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد أوامر متاحة لهذه المركبة.'**
  String get noCommandsAvailable;

  /// No description provided for @commandRequestedAt.
  ///
  /// In ar, this message translates to:
  /// **'تم تقديم الطلب'**
  String get commandRequestedAt;

  /// No description provided for @commandQueuedAt.
  ///
  /// In ar, this message translates to:
  /// **'أُضيف إلى قائمة الانتظار'**
  String get commandQueuedAt;

  /// No description provided for @commandSentAt.
  ///
  /// In ar, this message translates to:
  /// **'تم الإرسال إلى الجهاز'**
  String get commandSentAt;

  /// No description provided for @commandAckAt.
  ///
  /// In ar, this message translates to:
  /// **'استلمه الجهاز'**
  String get commandAckAt;

  /// No description provided for @commandFinishedAt.
  ///
  /// In ar, this message translates to:
  /// **'اكتمل التنفيذ'**
  String get commandFinishedAt;

  /// No description provided for @commandResult.
  ///
  /// In ar, this message translates to:
  /// **'النتيجة'**
  String get commandResult;

  /// No description provided for @linkCommands.
  ///
  /// In ar, this message translates to:
  /// **'الأوامر'**
  String get linkCommands;

  /// No description provided for @commandFor.
  ///
  /// In ar, this message translates to:
  /// **'لـ {plate}'**
  String commandFor(String plate);

  /// No description provided for @loadMore.
  ///
  /// In ar, this message translates to:
  /// **'عرض المزيد'**
  String get loadMore;

  /// No description provided for @commandDetails.
  ///
  /// In ar, this message translates to:
  /// **'تفاصيل الطلب'**
  String get commandDetails;

  /// No description provided for @commandReasonShown.
  ///
  /// In ar, this message translates to:
  /// **'السبب: {reason}'**
  String commandReasonShown(String reason);

  /// No description provided for @commandsNoAccess.
  ///
  /// In ar, this message translates to:
  /// **'ليست لديك صلاحية عرض أوامر هذه المركبة.'**
  String get commandsNoAccess;

  /// No description provided for @stageOverdue.
  ///
  /// In ar, this message translates to:
  /// **'متأخرة'**
  String get stageOverdue;

  /// No description provided for @stageDue.
  ///
  /// In ar, this message translates to:
  /// **'مستحقة'**
  String get stageDue;

  /// No description provided for @stageUpcoming.
  ///
  /// In ar, this message translates to:
  /// **'قادمة'**
  String get stageUpcoming;

  /// No description provided for @wasDueAtKm.
  ///
  /// In ar, this message translates to:
  /// **'كانت مستحقة عند {km} كم'**
  String wasDueAtKm(String km);

  /// No description provided for @wasDueOn.
  ///
  /// In ar, this message translates to:
  /// **'كان موعد الاستحقاق في {date}'**
  String wasDueOn(String date);

  /// No description provided for @dueAtKm.
  ///
  /// In ar, this message translates to:
  /// **'مستحقة عند {km} كم'**
  String dueAtKm(String km);

  /// No description provided for @dueOn.
  ///
  /// In ar, this message translates to:
  /// **'موعد الاستحقاق: {date}'**
  String dueOn(String date);

  /// No description provided for @emptyOverdue.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد أعمال صيانة متأخرة'**
  String get emptyOverdue;

  /// No description provided for @emptyDue.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد أعمال صيانة مستحقة'**
  String get emptyDue;

  /// No description provided for @emptyUpcoming.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد أعمال صيانة قادمة'**
  String get emptyUpcoming;

  /// No description provided for @expiringDocuments.
  ///
  /// In ar, this message translates to:
  /// **'وثائق قاربت صلاحيتها على الانتهاء'**
  String get expiringDocuments;

  /// No description provided for @driverLicence.
  ///
  /// In ar, this message translates to:
  /// **'رخصة سائق'**
  String get driverLicence;

  /// No description provided for @maintenancePartial.
  ///
  /// In ar, this message translates to:
  /// **'تعذّرت قراءة بيانات الصيانة لبعض المركبات. اسحب الشاشة للتحديث.'**
  String get maintenancePartial;

  /// No description provided for @maintenanceLoadError.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر تحميل بيانات الصيانة.'**
  String get maintenanceLoadError;

  /// No description provided for @zonesHeader.
  ///
  /// In ar, this message translates to:
  /// **'{name} · المناطق'**
  String zonesHeader(String name);

  /// No description provided for @linkedZones.
  ///
  /// In ar, this message translates to:
  /// **'المناطق المرتبطة'**
  String get linkedZones;

  /// No description provided for @zonesCount.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =0{لا توجد مناطق} =1{منطقة واحدة} =2{منطقتان} few{{count} مناطق} other{{count} منطقة}}'**
  String zonesCount(int count);

  /// No description provided for @zonesEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد مناطق مرتبطة بهذه المركبة'**
  String get zonesEmpty;

  /// No description provided for @zonesEmptyBody.
  ///
  /// In ar, this message translates to:
  /// **'يمكن لمدير الشركة إنشاء المناطق وربطها من لوحة الويب.'**
  String get zonesEmptyBody;

  /// No description provided for @zonesError.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر تحميل المناطق.'**
  String get zonesError;

  /// No description provided for @zoneInside.
  ///
  /// In ar, this message translates to:
  /// **'داخل المنطقة'**
  String get zoneInside;

  /// No description provided for @zoneOutside.
  ///
  /// In ar, this message translates to:
  /// **'خارج المنطقة'**
  String get zoneOutside;

  /// No description provided for @zoneUnknown.
  ///
  /// In ar, this message translates to:
  /// **'غير معروف'**
  String get zoneUnknown;

  /// No description provided for @zoneCircle.
  ///
  /// In ar, this message translates to:
  /// **'دائرة {size}'**
  String zoneCircle(String size);

  /// No description provided for @zonePolygon.
  ///
  /// In ar, this message translates to:
  /// **'مضلّع'**
  String get zonePolygon;

  /// No description provided for @metres.
  ///
  /// In ar, this message translates to:
  /// **'{value} م'**
  String metres(String value);

  /// No description provided for @kilometres.
  ///
  /// In ar, this message translates to:
  /// **'{value} كم'**
  String kilometres(String value);

  /// No description provided for @triggerEntry.
  ///
  /// In ar, this message translates to:
  /// **'تنبيه عند الدخول'**
  String get triggerEntry;

  /// No description provided for @triggerExit.
  ///
  /// In ar, this message translates to:
  /// **'تنبيه عند الخروج'**
  String get triggerExit;

  /// No description provided for @triggerBoth.
  ///
  /// In ar, this message translates to:
  /// **'دخول وخروج'**
  String get triggerBoth;

  /// No description provided for @triggerStay.
  ///
  /// In ar, this message translates to:
  /// **'مكوث'**
  String get triggerStay;

  /// No description provided for @zoneNoRules.
  ///
  /// In ar, this message translates to:
  /// **'بدون قواعد'**
  String get zoneNoRules;

  /// No description provided for @zoneScheduled.
  ///
  /// In ar, this message translates to:
  /// **'وفق جدول زمني'**
  String get zoneScheduled;

  /// No description provided for @zoneCritical.
  ///
  /// In ar, this message translates to:
  /// **'حرجة'**
  String get zoneCritical;

  /// No description provided for @recentCrossings.
  ///
  /// In ar, this message translates to:
  /// **'أحدث حالات الدخول والخروج'**
  String get recentCrossings;

  /// No description provided for @enteredZone.
  ///
  /// In ar, this message translates to:
  /// **'دخل {name}'**
  String enteredZone(String name);

  /// No description provided for @exitedZone.
  ///
  /// In ar, this message translates to:
  /// **'خرج من {name}'**
  String exitedZone(String name);

  /// No description provided for @stayedZone.
  ///
  /// In ar, this message translates to:
  /// **'مكث في {name}'**
  String stayedZone(String name);

  /// No description provided for @noCrossings.
  ///
  /// In ar, this message translates to:
  /// **'لم تُسجّل أي حالات دخول أو خروج خلال الأيام السبعة الماضية'**
  String get noCrossings;

  /// No description provided for @unknownZoneName.
  ///
  /// In ar, this message translates to:
  /// **'منطقة'**
  String get unknownZoneName;

  /// No description provided for @editButton.
  ///
  /// In ar, this message translates to:
  /// **'تعديل'**
  String get editButton;

  /// No description provided for @saveButton.
  ///
  /// In ar, this message translates to:
  /// **'حفظ'**
  String get saveButton;

  /// No description provided for @fullNameLabel.
  ///
  /// In ar, this message translates to:
  /// **'الاسم'**
  String get fullNameLabel;

  /// No description provided for @phoneLabel.
  ///
  /// In ar, this message translates to:
  /// **'الهاتف'**
  String get phoneLabel;

  /// No description provided for @companyLabel.
  ///
  /// In ar, this message translates to:
  /// **'الشركة'**
  String get companyLabel;

  /// No description provided for @roleLabel.
  ///
  /// In ar, this message translates to:
  /// **'الدور'**
  String get roleLabel;

  /// No description provided for @nameLength.
  ///
  /// In ar, this message translates to:
  /// **'يجب أن يتراوح طول الاسم بين حرفين و60 حرفاً'**
  String get nameLength;

  /// No description provided for @phoneInvalid.
  ///
  /// In ar, this message translates to:
  /// **'رقم الهاتف غير صحيح. مثال: 0933 507 112'**
  String get phoneInvalid;

  /// No description provided for @profileAdminNote.
  ///
  /// In ar, this message translates to:
  /// **'لا يمكن تغيير البريد الإلكتروني والشركة والدور إلا من قِبل مدير النظام.'**
  String get profileAdminNote;

  /// No description provided for @profileSaved.
  ///
  /// In ar, this message translates to:
  /// **'تم حفظ الملف الشخصي'**
  String get profileSaved;

  /// No description provided for @profileLoadError.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر تحميل الملف الشخصي.'**
  String get profileLoadError;

  /// No description provided for @profileOffline.
  ///
  /// In ar, this message translates to:
  /// **'يتطلب التعديل الاتصال بالإنترنت.'**
  String get profileOffline;

  /// No description provided for @profileNotEditable.
  ///
  /// In ar, this message translates to:
  /// **'لا يمكنك تعديل الملف الشخصي حالياً. يُرجى تفعيل حسابك أولاً.'**
  String get profileNotEditable;

  /// No description provided for @roleCompanyAdmin.
  ///
  /// In ar, this message translates to:
  /// **'مدير شركة'**
  String get roleCompanyAdmin;

  /// No description provided for @roleFleetManager.
  ///
  /// In ar, this message translates to:
  /// **'مدير أسطول'**
  String get roleFleetManager;

  /// No description provided for @appearanceLabel.
  ///
  /// In ar, this message translates to:
  /// **'المظهر'**
  String get appearanceLabel;

  /// No description provided for @themeLight.
  ///
  /// In ar, this message translates to:
  /// **'فاتح'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In ar, this message translates to:
  /// **'داكن'**
  String get themeDark;

  /// No description provided for @themeSystem.
  ///
  /// In ar, this message translates to:
  /// **'حسب النظام'**
  String get themeSystem;

  /// No description provided for @languageDeviceNote.
  ///
  /// In ar, this message translates to:
  /// **'يتغير اتجاه الواجهة فوراً، وتُحفظ اللغة على هذا الجهاز.'**
  String get languageDeviceNote;

  /// No description provided for @notifySettingsSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'السرقة، الحوادث، الأوامر، التنبيهات'**
  String get notifySettingsSubtitle;

  /// No description provided for @notifyTheft.
  ///
  /// In ar, this message translates to:
  /// **'السرقة'**
  String get notifyTheft;

  /// No description provided for @notifyTheftHint.
  ///
  /// In ar, this message translates to:
  /// **'عند تفعيل وضع السرقة على إحدى المركبات'**
  String get notifyTheftHint;

  /// No description provided for @notifyIncidents.
  ///
  /// In ar, this message translates to:
  /// **'الحوادث'**
  String get notifyIncidents;

  /// No description provided for @notifyIncidentsHint.
  ///
  /// In ar, this message translates to:
  /// **'حادث جديد، أو تعيين، أو تصعيد، أو إعادة فتح'**
  String get notifyIncidentsHint;

  /// No description provided for @notifyCommands.
  ///
  /// In ar, this message translates to:
  /// **'الأوامر'**
  String get notifyCommands;

  /// No description provided for @notifyCommandsHint.
  ///
  /// In ar, this message translates to:
  /// **'عند تغير حالة أمر أرسلته إلى إحدى المركبات'**
  String get notifyCommandsHint;

  /// No description provided for @notifyAlerts.
  ///
  /// In ar, this message translates to:
  /// **'التنبيهات'**
  String get notifyAlerts;

  /// No description provided for @notifyAlertsHint.
  ///
  /// In ar, this message translates to:
  /// **'التنبيهات التي يتم رصدها على مركباتك'**
  String get notifyAlertsHint;

  /// No description provided for @notifyMinSeverity.
  ///
  /// In ar, this message translates to:
  /// **'أقل درجة خطورة'**
  String get notifyMinSeverity;

  /// No description provided for @notifySeverityLow.
  ///
  /// In ar, this message translates to:
  /// **'منخفضة'**
  String get notifySeverityLow;

  /// No description provided for @notifySeverityMedium.
  ///
  /// In ar, this message translates to:
  /// **'متوسطة'**
  String get notifySeverityMedium;

  /// No description provided for @notifySeverityHigh.
  ///
  /// In ar, this message translates to:
  /// **'عالية'**
  String get notifySeverityHigh;

  /// No description provided for @notifySeverityCritical.
  ///
  /// In ar, this message translates to:
  /// **'حرجة'**
  String get notifySeverityCritical;

  /// No description provided for @notifyBlockedByPhone.
  ///
  /// In ar, this message translates to:
  /// **'الإشعارات معطّلة لتطبيق إشارة من إعدادات الهاتف.'**
  String get notifyBlockedByPhone;

  /// No description provided for @notifySaveFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر حفظ التعديل. حاول مرة أخرى.'**
  String get notifySaveFailed;

  /// No description provided for @notifyTestButton.
  ///
  /// In ar, this message translates to:
  /// **'إرسال إشعار تجريبي'**
  String get notifyTestButton;

  /// No description provided for @notifyTestSent.
  ///
  /// In ar, this message translates to:
  /// **'تم الإرسال. من المفترض أن يصل الإشعار إلى هاتفك خلال لحظات.'**
  String get notifyTestSent;

  /// No description provided for @notifyTestDryRun.
  ///
  /// In ar, this message translates to:
  /// **'الخادم في وضع الاختبار؛ لذلك لن يصل إشعار إلى هاتفك.'**
  String get notifyTestDryRun;

  /// No description provided for @notifyTestNoDevice.
  ///
  /// In ar, this message translates to:
  /// **'هذا الهاتف غير مسجل بعد. حاول مرة أخرى بعد قليل.'**
  String get notifyTestNoDevice;

  /// No description provided for @notifyTestFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر إرسال الإشعار التجريبي. حاول مرة أخرى.'**
  String get notifyTestFailed;

  /// No description provided for @securityTitle.
  ///
  /// In ar, this message translates to:
  /// **'الأمان'**
  String get securityTitle;

  /// No description provided for @securitySubtitle.
  ///
  /// In ar, this message translates to:
  /// **'كلمة المرور، تطبيق المصادقة، الجلسات'**
  String get securitySubtitle;

  /// No description provided for @changePasswordTitle.
  ///
  /// In ar, this message translates to:
  /// **'تغيير كلمة المرور'**
  String get changePasswordTitle;

  /// No description provided for @currentPasswordLabel.
  ///
  /// In ar, this message translates to:
  /// **'كلمة المرور الحالية'**
  String get currentPasswordLabel;

  /// No description provided for @ruleLength.
  ///
  /// In ar, this message translates to:
  /// **'12 حرفاً على الأقل'**
  String get ruleLength;

  /// No description provided for @ruleCase.
  ///
  /// In ar, this message translates to:
  /// **'حرف كبير وحرف صغير'**
  String get ruleCase;

  /// No description provided for @ruleDigit.
  ///
  /// In ar, this message translates to:
  /// **'رقم واحد على الأقل'**
  String get ruleDigit;

  /// No description provided for @ruleSymbol.
  ///
  /// In ar, this message translates to:
  /// **'رمز واحد على الأقل'**
  String get ruleSymbol;

  /// No description provided for @currentPasswordRequired.
  ///
  /// In ar, this message translates to:
  /// **'اكتب كلمة المرور الحالية'**
  String get currentPasswordRequired;

  /// No description provided for @currentPasswordInvalid.
  ///
  /// In ar, this message translates to:
  /// **'كلمة المرور الحالية غير صحيحة'**
  String get currentPasswordInvalid;

  /// No description provided for @passwordRateLimited.
  ///
  /// In ar, this message translates to:
  /// **'عدد المحاولات كبير. حاول مرة أخرى بعد قليل.'**
  String get passwordRateLimited;

  /// No description provided for @passwordWeak.
  ///
  /// In ar, this message translates to:
  /// **'كلمة المرور لا تستوفي الشروط المطلوبة'**
  String get passwordWeak;

  /// No description provided for @passwordSame.
  ///
  /// In ar, this message translates to:
  /// **'يجب أن تختلف كلمة المرور الجديدة عن كلمة المرور الحالية.'**
  String get passwordSame;

  /// No description provided for @passwordHistory.
  ///
  /// In ar, this message translates to:
  /// **'سبق أن استخدمت كلمة المرور هذه. اختر كلمة مرور جديدة.'**
  String get passwordHistory;

  /// No description provided for @passwordChanged.
  ///
  /// In ar, this message translates to:
  /// **'تم تغيير كلمة المرور وإنهاء الجلسات على الأجهزة الأخرى.'**
  String get passwordChanged;

  /// No description provided for @passwordOffline.
  ///
  /// In ar, this message translates to:
  /// **'يتطلب تغيير كلمة المرور اتصالاً بالإنترنت.'**
  String get passwordOffline;

  /// No description provided for @changePasswordButton.
  ///
  /// In ar, this message translates to:
  /// **'غيّر كلمة المرور'**
  String get changePasswordButton;

  /// No description provided for @appVersionLabel.
  ///
  /// In ar, this message translates to:
  /// **'نسخة التطبيق'**
  String get appVersionLabel;

  /// No description provided for @lastDataUpdate.
  ///
  /// In ar, this message translates to:
  /// **'آخر تحديث للبيانات'**
  String get lastDataUpdate;

  /// No description provided for @notYet.
  ///
  /// In ar, this message translates to:
  /// **'لم يحدث بعد'**
  String get notYet;

  /// No description provided for @monitoringAllDay.
  ///
  /// In ar, this message translates to:
  /// **'مركز المراقبة 24/7'**
  String get monitoringAllDay;

  /// No description provided for @supportLabel.
  ///
  /// In ar, this message translates to:
  /// **'الدعم الفني'**
  String get supportLabel;

  /// No description provided for @licencesLabel.
  ///
  /// In ar, this message translates to:
  /// **'التراخيص مفتوحة المصدر'**
  String get licencesLabel;

  /// No description provided for @sessionsTitle.
  ///
  /// In ar, this message translates to:
  /// **'الجلسات النشطة'**
  String get sessionsTitle;

  /// No description provided for @thisDevice.
  ///
  /// In ar, this message translates to:
  /// **'هذا الجهاز'**
  String get thisDevice;

  /// No description provided for @otherSession.
  ///
  /// In ar, this message translates to:
  /// **'جلسة على جهاز آخر'**
  String get otherSession;

  /// No description provided for @sessionStarted.
  ///
  /// In ar, this message translates to:
  /// **'بدأت في {time}'**
  String sessionStarted(String time);

  /// No description provided for @sessionLastActive.
  ///
  /// In ar, this message translates to:
  /// **'آخر نشاط: {time}'**
  String sessionLastActive(String time);

  /// No description provided for @sessionCurrent.
  ///
  /// In ar, this message translates to:
  /// **'الحالي'**
  String get sessionCurrent;

  /// No description provided for @sessionConnected.
  ///
  /// In ar, this message translates to:
  /// **'متصل الآن'**
  String get sessionConnected;

  /// No description provided for @endSession.
  ///
  /// In ar, this message translates to:
  /// **'إنهاء'**
  String get endSession;

  /// No description provided for @endSessionTitle.
  ///
  /// In ar, this message translates to:
  /// **'هل تريد إنهاء هذه الجلسة؟'**
  String get endSessionTitle;

  /// No description provided for @endSessionBody.
  ///
  /// In ar, this message translates to:
  /// **'سيتم تسجيل الخروج من الحساب على الجهاز الآخر فوراً.'**
  String get endSessionBody;

  /// No description provided for @sessionsError.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر تحميل الجلسات.'**
  String get sessionsError;

  /// No description provided for @sessionEndFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر إنهاء الجلسة. حاول مرة أخرى.'**
  String get sessionEndFailed;

  /// No description provided for @sessionEndNotAllowed.
  ///
  /// In ar, this message translates to:
  /// **'ليست لديك صلاحية إنهاء هذه الجلسة.'**
  String get sessionEndNotAllowed;

  /// No description provided for @sessionsOneAtATime.
  ///
  /// In ar, this message translates to:
  /// **'يسمح الحساب بجلسة واحدة فقط في كل مرة؛ يؤدي تسجيل الدخول من جهاز آخر إلى تسجيل الخروج من الجهاز الأول.'**
  String get sessionsOneAtATime;

  /// No description provided for @signOutEverywhere.
  ///
  /// In ar, this message translates to:
  /// **'الخروج من كل الأجهزة'**
  String get signOutEverywhere;

  /// No description provided for @signOutEverywhereTitle.
  ///
  /// In ar, this message translates to:
  /// **'الخروج من كل الأجهزة؟'**
  String get signOutEverywhereTitle;

  /// No description provided for @signOutEverywhereBody.
  ///
  /// In ar, this message translates to:
  /// **'سيتم إنهاء جميع جلسات حسابك، بما فيها جلسة هذا الجهاز، وستعود إلى شاشة تسجيل الدخول.'**
  String get signOutEverywhereBody;

  /// No description provided for @signOutEverywhereConfirm.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل الخروج من جميع الأجهزة'**
  String get signOutEverywhereConfirm;

  /// No description provided for @signOutEverywhereFailed.
  ///
  /// In ar, this message translates to:
  /// **'لم نتلقَّ تأكيداً من الخادم، لذلك لم تُنهَ الجلسات. حاول مرة أخرى.'**
  String get signOutEverywhereFailed;

  /// No description provided for @actionNeedsConnection.
  ///
  /// In ar, this message translates to:
  /// **'تتطلب هذه العملية اتصالاً بالإنترنت.'**
  String get actionNeedsConnection;

  /// No description provided for @homeVehiclesUnit.
  ///
  /// In ar, this message translates to:
  /// **'مركبة'**
  String get homeVehiclesUnit;

  /// No description provided for @homeMovingNow.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =1{مركبة واحدة تتحرك الآن} =2{مركبتان تتحركان الآن} few{{count} مركبات تتحرك الآن} many{{count} مركبة تتحرك الآن} other{{count} مركبة تتحرك الآن}}'**
  String homeMovingNow(int count);

  /// No description provided for @homeNoneMoving.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد مركبات تتحرك حالياً'**
  String get homeNoneMoving;

  /// No description provided for @pulseAlerts.
  ///
  /// In ar, this message translates to:
  /// **'تنبيهات مفتوحة'**
  String get pulseAlerts;

  /// No description provided for @pulseIncidents.
  ///
  /// In ar, this message translates to:
  /// **'حوادث مفتوحة'**
  String get pulseIncidents;

  /// No description provided for @pulseMaintenance.
  ///
  /// In ar, this message translates to:
  /// **'صيانة متأخرة'**
  String get pulseMaintenance;

  /// No description provided for @homeLiveMap.
  ///
  /// In ar, this message translates to:
  /// **'الخريطة المباشرة'**
  String get homeLiveMap;

  /// No description provided for @openMap.
  ///
  /// In ar, this message translates to:
  /// **'عرض الخريطة'**
  String get openMap;

  /// No description provided for @onTheRoad.
  ///
  /// In ar, this message translates to:
  /// **'على الطريق الآن'**
  String get onTheRoad;

  /// No description provided for @mapUpdated.
  ///
  /// In ar, this message translates to:
  /// **'آخر تحديث {time}'**
  String mapUpdated(String time);

  /// No description provided for @homeMonitoringBody.
  ///
  /// In ar, this message translates to:
  /// **'فريق المراقبة مستعد للتعامل مع أي حالة طارئة'**
  String get homeMonitoringBody;

  /// No description provided for @callShort.
  ///
  /// In ar, this message translates to:
  /// **'اتصل'**
  String get callShort;

  /// No description provided for @homeNoPositions.
  ///
  /// In ar, this message translates to:
  /// **'لا تتوفر مواقع حتى الآن'**
  String get homeNoPositions;

  /// No description provided for @speedUnit.
  ///
  /// In ar, this message translates to:
  /// **'كم/س'**
  String get speedUnit;

  /// No description provided for @themeDeviceNote.
  ///
  /// In ar, this message translates to:
  /// **'يُطبّق فوراً ويُحفظ على هذا الجهاز. يتبع خيار «حسب النظام» إعدادات الهاتف.'**
  String get themeDeviceNote;

  /// No description provided for @vehicleAlertsTitle.
  ///
  /// In ar, this message translates to:
  /// **'تنبيهات المركبة'**
  String get vehicleAlertsTitle;

  /// No description provided for @vehicleAlertsEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد تنبيهات لهذه المركبة خلال الأيام الثلاثين الماضية'**
  String get vehicleAlertsEmpty;

  /// No description provided for @filtersTitle.
  ///
  /// In ar, this message translates to:
  /// **'الفلاتر'**
  String get filtersTitle;

  /// No description provided for @filtersStatus.
  ///
  /// In ar, this message translates to:
  /// **'الحالة'**
  String get filtersStatus;

  /// No description provided for @filtersGroup.
  ///
  /// In ar, this message translates to:
  /// **'المجموعة'**
  String get filtersGroup;

  /// No description provided for @filtersBranch.
  ///
  /// In ar, this message translates to:
  /// **'الفرع'**
  String get filtersBranch;

  /// No description provided for @filtersShow.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =0{عرض 0 مركبة} =1{عرض مركبة واحدة} =2{عرض مركبتين} few{عرض {count} مركبات} many{عرض {count} مركبة} other{عرض {count} مركبة}}'**
  String filtersShow(int count);

  /// No description provided for @filtersClear.
  ///
  /// In ar, this message translates to:
  /// **'مسح الكل'**
  String get filtersClear;

  /// No description provided for @filtersClearAction.
  ///
  /// In ar, this message translates to:
  /// **'مسح الفلاتر'**
  String get filtersClearAction;

  /// No description provided for @mapMyLocation.
  ///
  /// In ar, this message translates to:
  /// **'موقعي'**
  String get mapMyLocation;

  /// No description provided for @mapYouAreHere.
  ///
  /// In ar, this message translates to:
  /// **'موقعك'**
  String get mapYouAreHere;

  /// No description provided for @locationDenied.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر تحديد موقعك لأن إذن الوصول إلى الموقع مرفوض. يُرجى تفعيله من إعدادات الهاتف.'**
  String get locationDenied;

  /// No description provided for @locationServiceOff.
  ///
  /// In ar, this message translates to:
  /// **'خدمة الموقع معطّلة على الهاتف. فعّلها وحاول مرة أخرى.'**
  String get locationServiceOff;

  /// No description provided for @locationOpenSettings.
  ///
  /// In ar, this message translates to:
  /// **'فتح الإعدادات'**
  String get locationOpenSettings;

  /// No description provided for @locationFixFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر تحديد موقعك حالياً. حاول مرة أخرى.'**
  String get locationFixFailed;

  /// No description provided for @offlineMapsTitle.
  ///
  /// In ar, this message translates to:
  /// **'الخرائط بدون إنترنت'**
  String get offlineMapsTitle;

  /// No description provided for @offlineMapsIntro.
  ///
  /// In ar, this message translates to:
  /// **'قم بتنزيل خريطة البلد مرة واحدة، وبعد ذلك ستعمل الخريطة دون اتصال بالإنترنت.'**
  String get offlineMapsIntro;

  /// No description provided for @offlineMapsNone.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد خريطة مُنزّلة'**
  String get offlineMapsNone;

  /// No description provided for @offlineMapsWifiOnly.
  ///
  /// In ar, this message translates to:
  /// **'التنزيل عبر Wi-Fi فقط'**
  String get offlineMapsWifiOnly;

  /// No description provided for @offlineMapsWifiOnlyNote.
  ///
  /// In ar, this message translates to:
  /// **'قد يصل حجم الخرائط إلى مئات الميغابايت. كما تُنزّل التحديثات تلقائياً عبر Wi-Fi.'**
  String get offlineMapsWifiOnlyNote;

  /// No description provided for @offlineMapsInstalled.
  ///
  /// In ar, this message translates to:
  /// **'منزّلة · {version}'**
  String offlineMapsInstalled(Object version);

  /// No description provided for @offlineMapsDataDate.
  ///
  /// In ar, this message translates to:
  /// **'بيانات الخريطة من {date}'**
  String offlineMapsDataDate(Object date);

  /// No description provided for @offlineMapsUpdateAvailable.
  ///
  /// In ar, this message translates to:
  /// **'يتوفر إصدار جديد'**
  String get offlineMapsUpdateAvailable;

  /// No description provided for @offlineMapsDownload.
  ///
  /// In ar, this message translates to:
  /// **'تنزيل'**
  String get offlineMapsDownload;

  /// No description provided for @offlineMapsUpdate.
  ///
  /// In ar, this message translates to:
  /// **'تحديث'**
  String get offlineMapsUpdate;

  /// No description provided for @offlineMapsResume.
  ///
  /// In ar, this message translates to:
  /// **'متابعة'**
  String get offlineMapsResume;

  /// No description provided for @offlineMapsStop.
  ///
  /// In ar, this message translates to:
  /// **'إيقاف'**
  String get offlineMapsStop;

  /// No description provided for @offlineMapsDelete.
  ///
  /// In ar, this message translates to:
  /// **'حذف'**
  String get offlineMapsDelete;

  /// No description provided for @offlineMapsDeleteTitle.
  ///
  /// In ar, this message translates to:
  /// **'حذف خريطة {name}؟'**
  String offlineMapsDeleteTitle(Object name);

  /// No description provided for @offlineMapsDeleteBody.
  ///
  /// In ar, this message translates to:
  /// **'ستختفي الشوارع من الخريطة حتى تعيد تنزيلها.'**
  String get offlineMapsDeleteBody;

  /// No description provided for @offlineMapsSizeMb.
  ///
  /// In ar, this message translates to:
  /// **'{value} ميغابايت'**
  String offlineMapsSizeMb(Object value);

  /// No description provided for @offlineMapsSizeGb.
  ///
  /// In ar, this message translates to:
  /// **'{value} غيغابايت'**
  String offlineMapsSizeGb(Object value);

  /// No description provided for @offlineMapsProgress.
  ///
  /// In ar, this message translates to:
  /// **'{received} من {total}'**
  String offlineMapsProgress(Object received, Object total);

  /// No description provided for @offlineMapsPaused.
  ///
  /// In ar, this message translates to:
  /// **'متوقف عند {received} من {total}'**
  String offlineMapsPaused(Object received, Object total);

  /// No description provided for @offlineMapsStageStyle.
  ///
  /// In ar, this message translates to:
  /// **'جارٍ تجهيز نمط الخريطة…'**
  String get offlineMapsStageStyle;

  /// No description provided for @offlineMapsStageTiles.
  ///
  /// In ar, this message translates to:
  /// **'جارٍ تنزيل الخريطة…'**
  String get offlineMapsStageTiles;

  /// No description provided for @offlineMapsStageVerifying.
  ///
  /// In ar, this message translates to:
  /// **'جارٍ التحقق من الملف…'**
  String get offlineMapsStageVerifying;

  /// No description provided for @offlineMapsStageInstalling.
  ///
  /// In ar, this message translates to:
  /// **'جارٍ تثبيت الخريطة…'**
  String get offlineMapsStageInstalling;

  /// No description provided for @offlineMapsConfirmTitle.
  ///
  /// In ar, this message translates to:
  /// **'تنزيل خريطة {name}'**
  String offlineMapsConfirmTitle(Object name);

  /// No description provided for @offlineMapsConfirmBody.
  ///
  /// In ar, this message translates to:
  /// **'حجم الملف {size}. تأكد من توفر مساحة فارغة على الهاتف تعادل ضعفي حجم الملف أثناء التحديث.'**
  String offlineMapsConfirmBody(Object size);

  /// No description provided for @offlineMapsNeedsWifi.
  ///
  /// In ar, this message translates to:
  /// **'أنت غير متصل بشبكة Wi-Fi. هل تريد تنزيلها باستخدام بيانات الهاتف؟'**
  String get offlineMapsNeedsWifi;

  /// No description provided for @offlineMapsUseData.
  ///
  /// In ar, this message translates to:
  /// **'التنزيل عبر بيانات الهاتف'**
  String get offlineMapsUseData;

  /// No description provided for @offlineMapsOffline.
  ///
  /// In ar, this message translates to:
  /// **'لا يوجد اتصال بالإنترنت. الخرائط المُنزّلة متاحة، لكن التنزيل يتطلب الاتصال بالإنترنت.'**
  String get offlineMapsOffline;

  /// No description provided for @offlineMapsBusy.
  ///
  /// In ar, this message translates to:
  /// **'توجد خريطة قيد التنزيل حالياً. يُرجى الانتظار حتى اكتمال التنزيل.'**
  String get offlineMapsBusy;

  /// No description provided for @offlineMapsEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد خرائط منشورة حتى الآن.'**
  String get offlineMapsEmpty;

  /// No description provided for @offlineMapsForbidden.
  ///
  /// In ar, this message translates to:
  /// **'لا يملك حسابك صلاحية الوصول إلى الخرائط.'**
  String get offlineMapsForbidden;

  /// No description provided for @offlineMapsLoadFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر جلب قائمة الخرائط.'**
  String get offlineMapsLoadFailed;

  /// No description provided for @offlineMapsErrorInterrupted.
  ///
  /// In ar, this message translates to:
  /// **'انقطع التنزيل. اضغط على «متابعة» لاستئنافه من الموضع الذي توقف عنده.'**
  String get offlineMapsErrorInterrupted;

  /// No description provided for @offlineMapsErrorChecksum.
  ///
  /// In ar, this message translates to:
  /// **'الملف تالف وقد حُذف. أعد تنزيله.'**
  String get offlineMapsErrorChecksum;

  /// No description provided for @offlineMapsErrorNoSpace.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد مساحة تخزين كافية على الهاتف.'**
  String get offlineMapsErrorNoSpace;

  /// No description provided for @offlineMapsErrorFormat.
  ///
  /// In ar, this message translates to:
  /// **'لا يستطيع هذا الإصدار من التطبيق قراءة الخريطة المنشورة. يُرجى تحديث التطبيق.'**
  String get offlineMapsErrorFormat;

  /// No description provided for @offlineMapsErrorNoStyle.
  ///
  /// In ar, this message translates to:
  /// **'لم يُنشر نمط الخريطة على الخادم بعد. حاول مرة أخرى لاحقاً.'**
  String get offlineMapsErrorNoStyle;

  /// No description provided for @offlineMapsErrorNotPublished.
  ///
  /// In ar, this message translates to:
  /// **'لم تعد هذه الخريطة منشورة.'**
  String get offlineMapsErrorNotPublished;

  /// No description provided for @offlineMapsNoMapPrompt.
  ///
  /// In ar, this message translates to:
  /// **'لم تُنزّل خريطة الشوارع على الهاتف بعد'**
  String get offlineMapsNoMapPrompt;

  /// No description provided for @totpTitle.
  ///
  /// In ar, this message translates to:
  /// **'رمز تطبيق المصادقة'**
  String get totpTitle;

  /// No description provided for @totpBody.
  ///
  /// In ar, this message translates to:
  /// **'افتح تطبيق المصادقة على هاتفك واكتب الرمز المكوّن من 6 أرقام الظاهر لحساب Eshara.'**
  String get totpBody;

  /// No description provided for @totpCodeLabel.
  ///
  /// In ar, this message translates to:
  /// **'رمز تطبيق المصادقة من 6 أرقام'**
  String get totpCodeLabel;

  /// No description provided for @totpLostPhone.
  ///
  /// In ar, this message translates to:
  /// **'فقدت هاتفي؟ استخدم رمز استرداد'**
  String get totpLostPhone;

  /// No description provided for @totpUseApp.
  ///
  /// In ar, this message translates to:
  /// **'استخدم رمز تطبيق المصادقة'**
  String get totpUseApp;

  /// No description provided for @recoveryCodeLabel.
  ///
  /// In ar, this message translates to:
  /// **'رمز الاسترداد'**
  String get recoveryCodeLabel;

  /// No description provided for @recoveryCodeBody.
  ///
  /// In ar, this message translates to:
  /// **'اكتب أحد رموز الاسترداد التي حفظتها عند ربط التطبيق. كل رمز يعمل مرة واحدة.'**
  String get recoveryCodeBody;

  /// No description provided for @codeErrorWrongTotp.
  ///
  /// In ar, this message translates to:
  /// **'الرمز غير صحيح أو سبق استخدامه. انتظر الرمز التالي في التطبيق وحاول مجدداً.'**
  String get codeErrorWrongTotp;

  /// No description provided for @codeErrorWrongRecovery.
  ///
  /// In ar, this message translates to:
  /// **'رمز الاسترداد غير صحيح أو سبق استخدامه.'**
  String get codeErrorWrongRecovery;

  /// No description provided for @codeAttemptsLeft.
  ///
  /// In ar, this message translates to:
  /// **'المحاولات المتبقية: {count}'**
  String codeAttemptsLeft(int count);

  /// No description provided for @codeErrorTotpLocked.
  ///
  /// In ar, this message translates to:
  /// **'رموز خاطئة كثيرة. أُوقف الإدخال حتى الساعة {time}.'**
  String codeErrorTotpLocked(String time);

  /// No description provided for @codeErrorRecoveryFormat.
  ///
  /// In ar, this message translates to:
  /// **'اكتب رمز الاسترداد كما حفظته (20 حرفاً على الأكثر).'**
  String get codeErrorRecoveryFormat;

  /// No description provided for @codeErrorTotpUnreadable.
  ///
  /// In ar, this message translates to:
  /// **'تعذّرت قراءة إعداد تطبيق المصادقة لهذا الحساب. اطلب من مدير النظام إعادة ضبط التطبيق.'**
  String get codeErrorTotpUnreadable;

  /// No description provided for @totpSetupTitle.
  ///
  /// In ar, this message translates to:
  /// **'ربط تطبيق المصادقة'**
  String get totpSetupTitle;

  /// No description provided for @totpSetupRequiredBody.
  ///
  /// In ar, this message translates to:
  /// **'حسابك يتطلب تطبيق مصادقة. امسح الرمز بتطبيق مثل Google Authenticator أو Microsoft Authenticator، وسيظهر الحساب فيه باسم Eshara.'**
  String get totpSetupRequiredBody;

  /// No description provided for @totpSetupBody.
  ///
  /// In ar, this message translates to:
  /// **'امسح الرمز بتطبيق مصادقة مثل Google Authenticator أو Microsoft Authenticator، وسيظهر الحساب فيه باسم Eshara.'**
  String get totpSetupBody;

  /// No description provided for @totpQrLabel.
  ///
  /// In ar, this message translates to:
  /// **'رمز QR لربط تطبيق المصادقة'**
  String get totpQrLabel;

  /// No description provided for @totpOpenApp.
  ///
  /// In ar, this message translates to:
  /// **'افتح في تطبيق المصادقة'**
  String get totpOpenApp;

  /// No description provided for @totpOpenAppHint.
  ///
  /// In ar, this message translates to:
  /// **'لا يمكن مسح الرمز بالهاتف نفسه، فافتح التطبيق مباشرة من هنا.'**
  String get totpOpenAppHint;

  /// No description provided for @totpNoApp.
  ///
  /// In ar, this message translates to:
  /// **'لم نجد تطبيق مصادقة على هذا الهاتف. ثبّت واحداً أو اكتب المفتاح يدوياً.'**
  String get totpNoApp;

  /// No description provided for @totpManualKey.
  ///
  /// In ar, this message translates to:
  /// **'أو اكتب هذا المفتاح يدوياً في التطبيق'**
  String get totpManualKey;

  /// No description provided for @copyAction.
  ///
  /// In ar, this message translates to:
  /// **'نسخ'**
  String get copyAction;

  /// No description provided for @copiedMessage.
  ///
  /// In ar, this message translates to:
  /// **'تم النسخ'**
  String get copiedMessage;

  /// No description provided for @totpSetupExpiresIn.
  ///
  /// In ar, this message translates to:
  /// **'تنتهي مهلة الربط بعد {time}'**
  String totpSetupExpiresIn(String time);

  /// No description provided for @totpSetupExpired.
  ///
  /// In ar, this message translates to:
  /// **'انتهت مهلة ربط التطبيق (10 دقائق). ابدأ من جديد.'**
  String get totpSetupExpired;

  /// No description provided for @totpRestart.
  ///
  /// In ar, this message translates to:
  /// **'ابدأ من جديد'**
  String get totpRestart;

  /// No description provided for @totpSetupCodeLabel.
  ///
  /// In ar, this message translates to:
  /// **'اكتب أول رمز يظهر في التطبيق'**
  String get totpSetupCodeLabel;

  /// No description provided for @totpConfirm.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد الربط'**
  String get totpConfirm;

  /// No description provided for @recoveryCodesTitle.
  ///
  /// In ar, this message translates to:
  /// **'رموز الاسترداد'**
  String get recoveryCodesTitle;

  /// No description provided for @recoveryCodesWarning.
  ///
  /// In ar, this message translates to:
  /// **'تظهر هذه الرموز مرة واحدة فقط. احفظها في مكان آمن: إذا فقدت هاتفك تدخل بأحدها، وكل رمز يعمل مرة واحدة.'**
  String get recoveryCodesWarning;

  /// No description provided for @recoveryCodesCopy.
  ///
  /// In ar, this message translates to:
  /// **'نسخ الرموز'**
  String get recoveryCodesCopy;

  /// No description provided for @recoveryCodesSave.
  ///
  /// In ar, this message translates to:
  /// **'حفظ كملف نصي'**
  String get recoveryCodesSave;

  /// No description provided for @recoveryCodesSaved.
  ///
  /// In ar, this message translates to:
  /// **'حفظتها في مكان آمن'**
  String get recoveryCodesSaved;

  /// No description provided for @recoveryCodesContinue.
  ///
  /// In ar, this message translates to:
  /// **'متابعة'**
  String get recoveryCodesContinue;

  /// No description provided for @recoveryCodesFileTitle.
  ///
  /// In ar, this message translates to:
  /// **'رموز الاسترداد لحساب Eshara. كل رمز يعمل مرة واحدة.'**
  String get recoveryCodesFileTitle;

  /// No description provided for @recoveryUsedTitle.
  ///
  /// In ar, this message translates to:
  /// **'دخلت برمز استرداد'**
  String get recoveryUsedTitle;

  /// No description provided for @recoveryUsedBody.
  ///
  /// In ar, this message translates to:
  /// **'إذا كان لديك هاتف جديد فاربطه بتطبيق المصادقة من إعدادات الأمان. وإذا نفدت رموزك، يعيد السوبر أدمن ضبط التطبيق لك.'**
  String get recoveryUsedBody;

  /// No description provided for @recoveryUsedLink.
  ///
  /// In ar, this message translates to:
  /// **'ربط الهاتف الآن'**
  String get recoveryUsedLink;

  /// No description provided for @later.
  ///
  /// In ar, this message translates to:
  /// **'لاحقاً'**
  String get later;

  /// No description provided for @mfaTitle.
  ///
  /// In ar, this message translates to:
  /// **'تطبيق المصادقة'**
  String get mfaTitle;

  /// No description provided for @mfaOn.
  ///
  /// In ar, this message translates to:
  /// **'مفعّل'**
  String get mfaOn;

  /// No description provided for @mfaOff.
  ///
  /// In ar, this message translates to:
  /// **'غير مفعّل'**
  String get mfaOff;

  /// No description provided for @mfaEnabledSince.
  ///
  /// In ar, this message translates to:
  /// **'مفعّل منذ {date}'**
  String mfaEnabledSince(String date);

  /// No description provided for @mfaOffBody.
  ///
  /// In ar, this message translates to:
  /// **'عند التفعيل يطلب الدخول رمزاً من تطبيق المصادقة على هاتفك.'**
  String get mfaOffBody;

  /// No description provided for @mfaRequiredNote.
  ///
  /// In ar, this message translates to:
  /// **'دورك يتطلب تطبيق المصادقة، فلا يمكن إيقافه.'**
  String get mfaRequiredNote;

  /// No description provided for @mfaCodesLeft.
  ///
  /// In ar, this message translates to:
  /// **'رموز الاسترداد المتبقية: {count}'**
  String mfaCodesLeft(int count);

  /// No description provided for @mfaCodesLow.
  ///
  /// In ar, this message translates to:
  /// **'بقي لديك عدد قليل من رموز الاسترداد. أنشئ رموزاً جديدة.'**
  String get mfaCodesLow;

  /// No description provided for @mfaSetupPending.
  ///
  /// In ar, this message translates to:
  /// **'يوجد ربط بدأ ولم يُؤكَّد بعد.'**
  String get mfaSetupPending;

  /// No description provided for @mfaEnable.
  ///
  /// In ar, this message translates to:
  /// **'تفعيل تطبيق المصادقة'**
  String get mfaEnable;

  /// No description provided for @mfaChangePhone.
  ///
  /// In ar, this message translates to:
  /// **'ربط هاتف جديد'**
  String get mfaChangePhone;

  /// No description provided for @mfaNewCodes.
  ///
  /// In ar, this message translates to:
  /// **'رموز استرداد جديدة'**
  String get mfaNewCodes;

  /// No description provided for @mfaDisable.
  ///
  /// In ar, this message translates to:
  /// **'إيقاف تطبيق المصادقة'**
  String get mfaDisable;

  /// No description provided for @mfaLoadError.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر تحميل حالة تطبيق المصادقة.'**
  String get mfaLoadError;

  /// No description provided for @mfaEnableBody.
  ///
  /// In ar, this message translates to:
  /// **'اكتب كلمة المرور للمتابعة.'**
  String get mfaEnableBody;

  /// No description provided for @mfaChangePhoneBody.
  ///
  /// In ar, this message translates to:
  /// **'يبقى التطبيق الحالي يعمل حتى تؤكد الهاتف الجديد.'**
  String get mfaChangePhoneBody;

  /// No description provided for @mfaNewCodesBody.
  ///
  /// In ar, this message translates to:
  /// **'الرموز القديمة تتوقف عن العمل فوراً.'**
  String get mfaNewCodesBody;

  /// No description provided for @mfaDisableBody.
  ///
  /// In ar, this message translates to:
  /// **'سيعود الدخول إلى كلمة المرور وحدها.'**
  String get mfaDisableBody;

  /// No description provided for @mfaContinue.
  ///
  /// In ar, this message translates to:
  /// **'متابعة'**
  String get mfaContinue;

  /// No description provided for @mfaEnabledDone.
  ///
  /// In ar, this message translates to:
  /// **'فُعّل تطبيق المصادقة.'**
  String get mfaEnabledDone;

  /// No description provided for @mfaDisabledDone.
  ///
  /// In ar, this message translates to:
  /// **'أُوقف تطبيق المصادقة.'**
  String get mfaDisabledDone;

  /// No description provided for @mfaCodesDone.
  ///
  /// In ar, this message translates to:
  /// **'أُنشئت رموز استرداد جديدة.'**
  String get mfaCodesDone;

  /// No description provided for @mfaPasswordLocked.
  ///
  /// In ar, this message translates to:
  /// **'محاولات خاطئة كثيرة لكلمة المرور. حاول مجدداً بعد الساعة {time}.'**
  String mfaPasswordLocked(String time);

  /// No description provided for @mfaStateChanged.
  ///
  /// In ar, this message translates to:
  /// **'تغيّرت حالة تطبيق المصادقة، فحدّثنا الصفحة.'**
  String get mfaStateChanged;

  /// No description provided for @sessionUnknownDevice.
  ///
  /// In ar, this message translates to:
  /// **'جهاز غير معروف'**
  String get sessionUnknownDevice;

  /// No description provided for @sessionAppVersion.
  ///
  /// In ar, this message translates to:
  /// **'التطبيق {version}'**
  String sessionAppVersion(String version);

  /// No description provided for @inboxMarkAllRead.
  ///
  /// In ar, this message translates to:
  /// **'تعليم الكل كمقروء'**
  String get inboxMarkAllRead;

  /// No description provided for @inboxAll.
  ///
  /// In ar, this message translates to:
  /// **'الكل'**
  String get inboxAll;

  /// No description provided for @inboxUnread.
  ///
  /// In ar, this message translates to:
  /// **'غير المقروءة ({count})'**
  String inboxUnread(int count);

  /// No description provided for @inboxEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد إشعارات بعد'**
  String get inboxEmpty;

  /// No description provided for @inboxNoUnread.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد إشعارات غير مقروءة'**
  String get inboxNoUnread;

  /// No description provided for @deviceBatteryLabel.
  ///
  /// In ar, this message translates to:
  /// **'بطارية الجهاز'**
  String get deviceBatteryLabel;

  /// No description provided for @gsmLabel.
  ///
  /// In ar, this message translates to:
  /// **'إشارة GSM'**
  String get gsmLabel;

  /// No description provided for @supplyVoltageLabel.
  ///
  /// In ar, this message translates to:
  /// **'جهد المركبة'**
  String get supplyVoltageLabel;

  /// No description provided for @percentValue.
  ///
  /// In ar, this message translates to:
  /// **'{value}٪'**
  String percentValue(int value);

  /// No description provided for @voltValue.
  ///
  /// In ar, this message translates to:
  /// **'{value} فولت'**
  String voltValue(String value);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
