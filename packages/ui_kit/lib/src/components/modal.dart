import 'package:flutter/material.dart';

import '../theme/pp_theme.dart';
import '../tokens/spacing.dart';
import '../tokens/typography.dart';
import 'button.dart';

/// Content panel for dialogs and sheets: title, body and stacked actions.
class PpModal extends StatelessWidget {
  const PpModal(
      {super.key,
      required this.title,
      this.child,
      this.actions = const <Widget>[]});

  final String title;
  final Widget? child;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final c = PpTokens.of(context).colors;
    return Container(
      constraints: const BoxConstraints(maxWidth: 420),
      padding: const EdgeInsets.all(PpSpacing.xl),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: c.outline, width: 2),
        boxShadow: PpShadows.lifted(c.shadowInk),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Semantics(
            header: true,
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: PpTypography.titleSmall.copyWith(color: c.textPrimary),
            ),
          ),
          if (child != null) ...<Widget>[
            const SizedBox(height: PpSpacing.md),
            child!,
          ],
          for (final Widget action in actions) ...<Widget>[
            const SizedBox(height: PpSpacing.sm),
            action,
          ],
        ],
      ),
    );
  }
}

/// Bottom sheet with a rounded top edge, safe-area aware.
Future<T?> showPpBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isDismissible = true,
}) {
  final c = PpTokens.of(context).colors;
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    isDismissible: isDismissible,
    backgroundColor: c.surface,
    barrierColor: c.scrim,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (BuildContext sheetContext) => Padding(
      padding: const EdgeInsets.all(PpSpacing.lg),
      child: builder(sheetContext),
    ),
  );
}

/// Centred dialog with the scrim colour from tokens.
Future<T?> showPpDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
}) {
  final c = PpTokens.of(context).colors;
  return showDialog<T>(
    context: context,
    barrierColor: c.scrim,
    barrierDismissible: barrierDismissible,
    builder: (BuildContext dialogContext) => Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.all(PpSpacing.lg),
      child: builder(dialogContext),
    ),
  );
}

/// Yes/no confirmation. Returns true only when the confirm action is chosen.
Future<bool> showPpConfirmDialog({
  required BuildContext context,
  required String title,
  required String message,
  required String confirmLabel,
  required String cancelLabel,
  bool danger = false,
}) async {
  final bool? result = await showPpDialog<bool>(
    context: context,
    builder: (BuildContext dialogContext) => PpModal(
      title: title,
      actions: <Widget>[
        PpButton(
          label: confirmLabel,
          variant: danger ? PpButtonVariant.danger : PpButtonVariant.primary,
          fullWidth: true,
          onPressed: () => Navigator.of(dialogContext).pop(true),
        ),
        PpButton(
          label: cancelLabel,
          variant: PpButtonVariant.ghost,
          fullWidth: true,
          onPressed: () => Navigator.of(dialogContext).pop(false),
        ),
      ],
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: PpTypography.bodySmall.copyWith(
          color: PpTokens.of(dialogContext).colors.textSecondary,
        ),
      ),
    ),
  );
  return result ?? false;
}
