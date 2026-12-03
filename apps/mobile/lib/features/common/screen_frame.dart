import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:ui_kit/ui_kit.dart';

/// Shared page frame: playful background, safe area, a header row with an
/// optional back button + title, scrollable body and an optional pinned
/// bottom action area (thumb zone).
class ScreenFrame extends StatelessWidget {
  const ScreenFrame({
    super.key,
    required this.child,
    this.title,
    this.onBack,
    this.trailing,
    this.bottom,
    this.scroll = true,
    this.maxWidth = 560,
  });

  final Widget child;
  final String? title;
  final VoidCallback? onBack;
  final Widget? trailing;
  final Widget? bottom;
  final bool scroll;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final body = Padding(
      padding: const EdgeInsets.symmetric(horizontal: PpSpacing.lg),
      child: child,
    );
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: PpBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (title != null || onBack != null || trailing != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(PpSpacing.sm,
                          PpSpacing.sm, PpSpacing.sm, PpSpacing.xs),
                      child: Row(
                        children: [
                          if (onBack != null)
                            PpIconButton(
                              icon: Icons.arrow_back_rounded,
                              semanticLabel: l10n.commonBack,
                              onPressed: onBack,
                            )
                          else
                            const SizedBox(width: PpSpacing.sm),
                          const SizedBox(width: PpSpacing.sm),
                          Expanded(
                            child: title == null
                                ? const SizedBox()
                                : Semantics(
                                    header: true,
                                    child: Text(
                                      title!,
                                      style: PpTypography.headline,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                          ),
                          if (trailing != null) trailing!,
                        ],
                      ),
                    ),
                  Expanded(
                    child: scroll
                        ? SingleChildScrollView(
                            padding: const EdgeInsets.only(
                                top: PpSpacing.sm, bottom: PpSpacing.xl),
                            child: body,
                          )
                        : body,
                  ),
                  if (bottom != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(PpSpacing.lg,
                          PpSpacing.sm, PpSpacing.lg, PpSpacing.lg),
                      child: bottom,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
