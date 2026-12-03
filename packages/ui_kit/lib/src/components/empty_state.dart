import 'package:flutter/material.dart';

import '../text/keep_all.dart';
import '../theme/pp_theme.dart';
import '../tokens/spacing.dart';
import '../tokens/typography.dart';

/// Centred placeholder for empty lists and "nothing here yet" screens.
class PpEmptyState extends StatelessWidget {
  const PpEmptyState({
    super.key,
    required this.title,
    this.message,
    this.icon = Icons.inbox_rounded,
    this.action,
  });

  final String title;
  final String? message;
  final IconData icon;

  /// Optional call to action, e.g. a [PpButton].
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final c = PpTokens.of(context).colors;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 320),
        child: Padding(
          padding: const EdgeInsets.all(PpSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              ExcludeSemantics(
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: c.surfaceMuted,
                    border: Border.all(color: c.outline, width: 2),
                  ),
                  child: Icon(icon, size: 36, color: c.brandPrimary),
                ),
              ),
              const SizedBox(height: PpSpacing.lg),
              Semantics(
                header: true,
                child: Text(
                  keepAll(title),
                  textAlign: TextAlign.center,
                  style: PpTypography.titleSmall.copyWith(color: c.textPrimary),
                ),
              ),
              if (message != null) ...<Widget>[
                const SizedBox(height: PpSpacing.sm),
                Text(
                  keepAll(message!),
                  textAlign: TextAlign.center,
                  style:
                      PpTypography.bodySmall.copyWith(color: c.textSecondary),
                ),
              ],
              if (action != null) ...<Widget>[
                const SizedBox(height: PpSpacing.lg),
                action!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}
