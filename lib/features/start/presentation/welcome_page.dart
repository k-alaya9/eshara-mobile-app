import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/app_routes.dart';
import '../../../core/localization/locale_controller.dart';
import '../../../core/storage/app_preferences.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../l10n/generated/app_localizations.dart';

/// M02: three slides on the first launch, with the language switch. Seen once, then the app opens on sign-in.
class WelcomeController extends GetxController {
  WelcomeController({AppPreferences? preferences})
    : _injectedPreferences = preferences;

  final AppPreferences? _injectedPreferences;
  AppPreferences get _preferences =>
      _injectedPreferences ?? Get.find<AppPreferences>();

  static const slideCount = 3;

  final page = 0.obs;
  final pager = PageController();

  bool get isLast => page.value == slideCount - 1;

  void next() {
    if (isLast) {
      finish();
      return;
    }
    pager.nextPage(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  Future<void> finish() async {
    await _preferences.setWelcomeSeen();
    await Get.offAllNamed<void>(AppRoutes.login);
  }

  @override
  void onClose() {
    pager.dispose();
    super.onClose();
  }
}

class WelcomeBinding extends Bindings {
  @override
  void dependencies() => Get.lazyPut(WelcomeController.new);
}

class WelcomePage extends GetView<WelcomeController> {
  const WelcomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final slides = [
      (
        icon: Icons.map_outlined,
        bg: AppColors.primaryTint,
        fg: AppColors.primary,
        title: l10n.welcomeSlide1Title,
        body: l10n.welcomeSlide1Body,
      ),
      (
        icon: Icons.notifications_active_outlined,
        bg: FeedbackColors.danger.tint,
        fg: FeedbackColors.danger.solid,
        title: l10n.welcomeSlide2Title,
        body: l10n.welcomeSlide2Body,
      ),
      (
        icon: Icons.support_agent_outlined,
        bg: FeedbackColors.success.tint,
        fg: FeedbackColors.success.ink,
        title: l10n.welcomeSlide3Title,
        body: l10n.welcomeSlide3Body,
      ),
    ];
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsetsDirectional.all(AppSizes.pagePadding),
          child: Column(
            children: [
              Row(
                children: [
                  const _LanguageSegments(),
                  const Spacer(),
                  TextButton(
                    onPressed: controller.finish,
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.textMuted,
                    ),
                    child: Text(l10n.welcomeSkip),
                  ),
                ],
              ),
              Expanded(
                child: PageView.builder(
                  controller: controller.pager,
                  itemCount: slides.length,
                  onPageChanged: (index) => controller.page.value = index,
                  itemBuilder: (context, index) {
                    final slide = slides[index];
                    return Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 220,
                          height: 220,
                          decoration: BoxDecoration(
                            color: slide.bg,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(slide.icon, size: 96, color: slide.fg),
                        ),
                        const SizedBox(height: AppSpacing.s8),
                        Text(
                          slide.title,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: AppSpacing.s3),
                        Text(
                          slide.body,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.textMuted,
                            height: 1.6,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
              Obx(
                () => Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < slides.length; i++)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsetsDirectional.symmetric(
                          horizontal: 3,
                        ),
                        width: controller.page.value == i ? 36 : 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: controller.page.value == i
                              ? AppColors.primary
                              : AppColors.borderStrong,
                          borderRadius: BorderRadius.circular(AppRadius.rfull),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.s6),
              Obx(
                () => PrimaryButton(
                  label: controller.isLast
                      ? l10n.welcomeStart
                      : l10n.welcomeNext,
                  onPressed: controller.next,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// «العربية | English» segmented switch of the welcome screen.
class _LanguageSegments extends StatelessWidget {
  const _LanguageSegments();

  @override
  Widget build(BuildContext context) {
    final locale = Get.find<LocaleController>();
    return Obx(() {
      final arabic = locale.isArabic;
      Widget segment(String label, bool selected, String code) {
        return Semantics(
          button: true,
          selected: selected,
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadius.rxl),
            onTap: () => locale.setLanguage(code),
            child: Container(
              constraints: const BoxConstraints(
                minHeight: AppSizes.touchTarget,
              ),
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: AppSpacing.s3,
              ),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? AppColors.surface : Colors.transparent,
                borderRadius: BorderRadius.circular(AppRadius.rxl),
              ),
              child: Text(
                label,
                style: TextStyle(
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                  color: selected ? AppColors.text : AppColors.textMuted,
                ),
              ),
            ),
          ),
        );
      }

      return Container(
        padding: const EdgeInsetsDirectional.all(4),
        decoration: BoxDecoration(
          color: AppColors.surfaceMuted,
          borderRadius: BorderRadius.circular(AppRadius.r2xl),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            segment('العربية', arabic, 'ar'),
            segment('English', !arabic, 'en'),
          ],
        ),
      );
    });
  }
}
