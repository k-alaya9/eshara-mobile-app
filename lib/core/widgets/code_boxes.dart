import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_tokens.dart';

/// A one-time code shown as one box per digit (M04). One text field sits over the boxes: it takes the keyboard,
/// paste and SMS / e-mail autofill, and the boxes show what it holds. Codes read left to right in both languages.
class CodeBoxes extends StatelessWidget {
  const CodeBoxes({
    super.key,
    required this.controller,
    required this.semanticLabel,
    this.length = 6,
    this.error = false,
    this.enabled = true,
    this.onCompleted,
    this.fieldKey,
  });

  final TextEditingController controller;
  final String semanticLabel;
  final int length;
  final bool error;
  final bool enabled;
  final VoidCallback? onCompleted;

  /// The key of the text field, for tests.
  final Key? fieldKey;

  @override
  Widget build(BuildContext context) {
    const none = InputBorder.none;
    return Directionality(
      textDirection: TextDirection.ltr,
      child: ValueListenableBuilder<TextEditingValue>(
        valueListenable: controller,
        builder: (context, value, _) {
          final text = value.text;
          return Stack(
            children: [
              Row(
                children: [
                  for (var i = 0; i < length; i++) ...[
                    if (i > 0) const SizedBox(width: AppSpacing.s2),
                    Expanded(
                      child: _Box(
                        digit: i < text.length ? text[i] : '',
                        active: enabled && i == text.length,
                        error: error,
                        enabled: enabled,
                      ),
                    ),
                  ],
                ],
              ),
              Positioned.fill(
                child: Semantics(
                  label: semanticLabel,
                  child: TextField(
                    key: fieldKey,
                    controller: controller,
                    enabled: enabled,
                    autofocus: true,
                    keyboardType: TextInputType.number,
                    autofillHints: const [AutofillHints.oneTimeCode],
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(length),
                    ],
                    showCursor: false,
                    enableInteractiveSelection: false,
                    style: const TextStyle(color: Colors.transparent),
                    onChanged: (value) {
                      if (value.length == length) {
                        onCompleted?.call();
                      }
                    },
                    decoration: const InputDecoration(
                      border: none,
                      enabledBorder: none,
                      focusedBorder: none,
                      errorBorder: none,
                      disabledBorder: none,
                      focusedErrorBorder: none,
                      filled: false,
                      counterText: '',
                      contentPadding: EdgeInsets.zero,
                      constraints: BoxConstraints(),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Box extends StatelessWidget {
  const _Box({
    required this.digit,
    required this.active,
    required this.error,
    required this.enabled,
  });

  final String digit;
  final bool active;
  final bool error;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final borderColor = error
        ? FeedbackColors.danger.solid
        : active
        ? AppColors.primary
        : AppColors.borderStrong;
    return AspectRatio(
      aspectRatio: 0.9,
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: enabled ? AppColors.surface : AppColors.surfaceMuted,
          borderRadius: BorderRadius.circular(AppRadius.r2xl),
          border: Border.all(
            color: borderColor,
            width: active || error ? 2 : 1,
          ),
        ),
        child: Text(
          digit,
          style: const TextStyle(
            fontSize: AppTextSize.t4xl,
            fontWeight: FontWeight.w700,
            fontFamily: AppFonts.mono,
            fontFamilyFallback: AppFonts.monoFallback,
          ),
        ),
      ),
    );
  }
}
