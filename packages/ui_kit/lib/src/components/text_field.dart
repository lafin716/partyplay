import 'package:flutter/material.dart';

import '../theme/pp_theme.dart';
import '../tokens/spacing.dart';
import '../tokens/typography.dart';

/// Rounded text field. [label] is always shown (not only as a hint) so it stays
/// readable at large text scales and is announced by screen readers.
class PpTextField extends StatelessWidget {
  const PpTextField({
    super.key,
    required this.label,
    this.controller,
    this.focusNode,
    this.hint,
    this.errorText,
    this.onChanged,
    this.onSubmitted,
    this.maxLength,
    this.keyboardType,
    this.textInputAction,
    this.autofocus = false,
    this.enabled = true,
  });

  final String label;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String? hint;
  final String? errorText;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final int? maxLength;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final bool autofocus;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final c = PpTokens.of(context).colors;

    OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(PpRadii.md),
          borderSide: BorderSide(color: color, width: width),
        );

    return TextField(
      controller: controller,
      focusNode: focusNode,
      enabled: enabled,
      autofocus: autofocus,
      maxLength: maxLength,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      cursorColor: c.brandPrimary,
      style: PpTypography.body.copyWith(color: c.textPrimary),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        errorText: errorText,
        filled: true,
        fillColor: c.surface,
        labelStyle: PpTypography.bodySmall.copyWith(color: c.textSecondary),
        floatingLabelStyle:
            PpTypography.caption.copyWith(color: c.brandPrimary),
        hintStyle: PpTypography.bodySmall.copyWith(color: c.textMuted),
        errorStyle: PpTypography.caption.copyWith(color: c.danger),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: PpSpacing.lg,
          vertical: PpSpacing.md,
        ),
        constraints: const BoxConstraints(minHeight: PpSpacing.touchTarget),
        border: border(c.outline, 2),
        enabledBorder: border(c.outline, 2),
        disabledBorder: border(c.outline, 2),
        focusedBorder: border(c.brandPrimary, 3),
        errorBorder: border(c.danger, 2),
        focusedErrorBorder: border(c.danger, 3),
      ),
    );
  }
}
