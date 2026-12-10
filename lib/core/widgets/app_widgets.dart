import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../l10n/generated/app_localizations.dart';
import '../localization/locale_controller.dart';
import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';
import 'brand_mark.dart';

/// The product logo: the mark in its own colours on a white rounded tile, the same in both themes.
class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key, this.size = 48});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.17),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(size * 0.28),
      ),
      child: const CustomPaint(painter: BrandMarkPainter()),
    );
  }
}

/// The main action of a screen: full width, 54 high, with a progress state that blocks a second press.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final child = loading
        ? const SizedBox.square(
            dimension: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2.4,
              color: Colors.white,
            ),
          )
        : Text(label, maxLines: 1, overflow: TextOverflow.ellipsis);
    return FilledButton(
      onPressed: loading ? null : onPressed,
      child: icon == null || loading
          ? child
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 20),
                const SizedBox(width: AppSpacing.s2),
                // A long label (or a large system font) shrinks instead of overflowing the button.
                Flexible(child: child),
              ],
            ),
    );
  }
}

/// A text field with its label above it, as in the designs.
class LabeledField extends StatelessWidget {
  const LabeledField({super.key, required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: AppTextSize.tbase,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: AppSpacing.s2),
        child,
      ],
    );
  }
}

enum MessageTone { danger, warning, info, success }

/// A message inside a form or a page (errors, notices). [reference] is the server's request id, for support.
class InlineMessage extends StatelessWidget {
  const InlineMessage({
    super.key,
    required this.text,
    this.tone = MessageTone.danger,
    this.reference,
  });

  final String text;
  final MessageTone tone;
  final String? reference;

  @override
  Widget build(BuildContext context) {
    final colors = switch (tone) {
      MessageTone.danger => FeedbackColors.danger,
      MessageTone.warning => FeedbackColors.warning,
      MessageTone.info => FeedbackColors.info,
      MessageTone.success => FeedbackColors.success,
    };
    final icon = switch (tone) {
      MessageTone.danger => Icons.error_outline,
      MessageTone.warning => Icons.warning_amber_rounded,
      MessageTone.info => Icons.info_outline,
      MessageTone.success => Icons.check_circle_outline,
    };
    final l10n = AppLocalizations.of(context);
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsetsDirectional.all(AppSpacing.s3),
        decoration: BoxDecoration(
          color: colors.tint,
          borderRadius: BorderRadius.circular(AppRadius.rxl),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: colors.ink, size: 20),
            const SizedBox(width: AppSpacing.s2),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(text, style: TextStyle(color: colors.ink)),
                  if (reference != null)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(top: 2),
                      child: Text(
                        l10n.errorReference(reference!),
                        style: TextStyle(
                          color: colors.ink,
                          fontSize: AppTextSize.txs,
                          fontFamily: AppFonts.mono,
                          fontFamilyFallback: AppFonts.monoFallback,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The strip at the top of a screen showing cached data: no connection, or data older than a day.
class StatusStrip extends StatelessWidget {
  const StatusStrip({super.key, required this.text, this.warning = false});

  final String text;
  final bool warning;

  @override
  Widget build(BuildContext context) {
    final colors = warning ? FeedbackColors.warning : FeedbackColors.neutral;
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        color: colors.tint,
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: AppSpacing.s4,
          vertical: AppSpacing.s2,
        ),
        child: Row(
          children: [
            Icon(
              warning ? Icons.history : Icons.cloud_off_outlined,
              size: 18,
              color: colors.ink,
            ),
            const SizedBox(width: AppSpacing.s2),
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                  color: colors.ink,
                  fontSize: AppTextSize.tsm,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A whole-screen state: offline, maintenance, error, empty.
class StateView extends StatelessWidget {
  const StateView({
    super.key,
    required this.icon,
    required this.title,
    this.body,
    this.actions = const [],
    this.dark = false,
  });

  final IconData icon;
  final String title;
  final String? body;
  final List<Widget> actions;

  /// White text, for the splash background.
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final fg = dark ? Colors.white : AppColors.text;
    final muted = dark ? Colors.white70 : AppColors.textMuted;
    return Padding(
      padding: const EdgeInsetsDirectional.all(AppSizes.pagePadding),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 40, color: muted),
          const SizedBox(height: AppSpacing.s4),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: fg,
              fontSize: AppTextSize.txl,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (body != null) ...[
            const SizedBox(height: AppSpacing.s2),
            Text(
              body!,
              textAlign: TextAlign.center,
              style: TextStyle(color: muted, height: 1.5),
            ),
          ],
          if (actions.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.s5),
            ...actions,
          ],
        ],
      ),
    );
  }
}

/// A grey placeholder block while the first load runs (no cache yet).
class SkeletonBox extends StatelessWidget {
  const SkeletonBox({super.key, this.height = 16, this.width, this.radius});

  final double height;
  final double? width;
  final double? radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      width: width,
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(radius ?? AppRadius.rxl),
      ),
    );
  }
}

/// The «English / العربية» switch. Flips the direction at once.
class LanguageToggleButton extends StatelessWidget {
  const LanguageToggleButton({super.key, this.onBrand = false});

  /// On the brand colour (the sign-in header): a light translucent pill.
  final bool onBrand;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return OutlinedButton(
      onPressed: () => Get.find<LocaleController>().toggle(),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(AppSizes.touchTarget * 2, AppSizes.touchTarget),
        backgroundColor: onBrand
            ? Colors.white.withValues(alpha: .14)
            : AppColors.surface,
        foregroundColor: onBrand ? Colors.white : AppColors.text,
        side: onBrand ? BorderSide.none : null,
        shape: const StadiumBorder(),
        textStyle: const TextStyle(
          fontFamily: AppFonts.sans,
          fontWeight: FontWeight.w600,
        ),
      ),
      child: Text(l10n.otherLanguage),
    );
  }
}
