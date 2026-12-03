import 'package:flutter/material.dart';

import '../theme/pp_theme.dart';
import '../tokens/spacing.dart';
import '../tokens/typography.dart';

/// Tone of a toast. Colour is paired with an icon and the message text.
enum PpToastTone { neutral, success, warning, danger }

/// Shows a floating snack-style toast. Replaces any toast currently visible.
void showPpToast(
  BuildContext context, {
  required String message,
  PpToastTone tone = PpToastTone.neutral,
  IconData? icon,
  Duration duration = const Duration(seconds: 3),
}) {
  final c = PpTokens.of(context).colors;
  final Color bg;
  final Color fg;
  final IconData defaultIcon;
  switch (tone) {
    case PpToastTone.neutral:
      bg = c.shadowInk;
      fg = c.textOnInverse;
      defaultIcon = Icons.info_outline_rounded;
    case PpToastTone.success:
      bg = c.success;
      fg = c.onSuccess;
      defaultIcon = Icons.check_circle_outline_rounded;
    case PpToastTone.warning:
      bg = c.warning;
      fg = c.onWarning;
      defaultIcon = Icons.warning_amber_rounded;
    case PpToastTone.danger:
      bg = c.danger;
      fg = c.onDanger;
      defaultIcon = Icons.error_outline_rounded;
  }

  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: bg,
        duration: duration,
        padding: const EdgeInsets.symmetric(
            horizontal: PpSpacing.lg, vertical: PpSpacing.md),
        content: Row(
          children: <Widget>[
            ExcludeSemantics(child: Icon(icon ?? defaultIcon, color: fg)),
            const SizedBox(width: PpSpacing.sm),
            Expanded(
              child: Text(message,
                  style: PpTypography.bodySmall.copyWith(color: fg)),
            ),
          ],
        ),
      ),
    );
}
