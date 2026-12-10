import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';

/// The brand header of the tab pages (home, vehicles, alerts, more): the brand colour with a rounded lower edge, the
/// title and a line under it, actions on the side, and the page's own controls inside ([child], padded) and below
/// them ([bottom], edge to edge, for a horizontal row of chips).
class BrandHeader extends StatelessWidget {
  const BrandHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.child,
    this.bottom,
    this.extraBottom = 0,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Widget? child;
  final Widget? bottom;

  /// Room under the controls for a card that rides up over the edge.
  final double extraBottom;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Container(
        padding: EdgeInsetsDirectional.only(
          top: MediaQuery.paddingOf(context).top + AppSpacing.s3,
          bottom: AppSpacing.s4 + extraBottom,
        ),
        decoration: BoxDecoration(
          color: AppColors.brand,
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: AppSpacing.s4,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: AppTextSize.t3xl,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (subtitle case final text?)
                          Text(
                            text,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: .75),
                              fontSize: AppTextSize.tsm,
                            ),
                          ),
                      ],
                    ),
                  ),
                  ?trailing,
                ],
              ),
            ),
            if (child case final content?) ...[
              const SizedBox(height: AppSpacing.s3),
              Padding(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AppSpacing.s4,
                ),
                child: content,
              ),
            ],
            if (bottom case final row?) ...[
              const SizedBox(height: AppSpacing.s3),
              row,
            ],
          ],
        ),
      ),
    );
  }
}

/// A light action on the brand header (a translucent pill).
class BrandHeaderAction extends StatelessWidget {
  const BrandHeaderAction({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final colour = Colors.white.withValues(alpha: enabled ? 1 : .5);
    return Material(
      color: Colors.white.withValues(alpha: enabled ? .14 : .08),
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onPressed,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.touchTarget),
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppSpacing.s3_5,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 18, color: colour),
                  const SizedBox(width: AppSpacing.s1_5),
                ],
                Text(
                  label,
                  style: TextStyle(
                    color: colour,
                    fontWeight: FontWeight.w600,
                    fontSize: AppTextSize.tsm,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The search box on the brand header: white, rounded, with a clear button while there is text.
class BrandSearchField extends StatelessWidget {
  const BrandSearchField({
    super.key,
    required this.controller,
    required this.hint,
    required this.onChanged,
    required this.onClear,
    required this.showClear,
    this.clearTooltip,
  });

  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;
  final bool showClear;
  final String? clearTooltip;

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder border() => OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.r2xl),
      borderSide: BorderSide.none,
    );
    return TextField(
      controller: controller,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: AppColors.surface,
        prefixIcon: const Icon(Icons.search_rounded),
        suffixIcon: showClear
            ? IconButton(
                tooltip: clearTooltip,
                icon: const Icon(Icons.close_rounded),
                onPressed: onClear,
              )
            : null,
        border: border(),
        enabledBorder: border(),
        focusedBorder: border(),
      ),
    );
  }
}

/// Tabs on the brand header: a translucent track, the selected tab white.
class BrandTabs<T> extends StatelessWidget {
  const BrandTabs({
    super.key,
    required this.tabs,
    required this.selected,
    required this.onSelected,
    this.keyPrefix,
  });

  final List<(T, String)> tabs;
  final T selected;
  final ValueChanged<T> onSelected;

  /// Each tab gets the key `<keyPrefix><value name>` (for tests).
  final String? keyPrefix;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.all(3),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(AppRadius.r2xl),
      ),
      child: Row(
        children: [
          for (final (value, label) in tabs)
            Expanded(
              child: Semantics(
                button: true,
                selected: value == selected,
                child: Material(
                  key: keyPrefix == null
                      ? null
                      : Key('$keyPrefix${value is Enum ? value.name : value}'),
                  color: value == selected ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(AppRadius.rxl),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(AppRadius.rxl),
                    onTap: () => onSelected(value),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 40),
                      alignment: Alignment.center,
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: AppSpacing.s1,
                      ),
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: value == selected
                              ? AppColors.primary
                              : Colors.white.withValues(alpha: .85),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
