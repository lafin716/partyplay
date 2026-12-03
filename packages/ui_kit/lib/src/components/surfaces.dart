import 'dart:async';

import 'package:flutter/material.dart';

import '../feedback/feedback_scope.dart';
import '../feedback/feedback_service.dart';
import '../theme/pp_theme.dart';
import '../tokens/motion.dart';
import '../tokens/spacing.dart';
import '../tokens/typography.dart';

/// Rounded white panel on the gradient background. Optional [onTap] (bouncy).
class PpCard extends StatefulWidget {
  const PpCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(PpSpacing.lg),
    this.color,
    this.onTap,
    this.highlighted = false,
    this.semanticLabel,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  /// Overrides the surface colour.
  final Color? color;
  final VoidCallback? onTap;

  /// Accent border + glow (e.g. the active player's panel).
  final bool highlighted;

  /// Used when the card is tappable.
  final String? semanticLabel;

  @override
  State<PpCard> createState() => _PpCardState();
}

class _PpCardState extends State<PpCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final c = PpTokens.of(context).colors;
    final bool tappable = widget.onTap != null;
    final Widget panel = AnimatedContainer(
      duration: PpMotion.adapt(context, PpMotion.normal),
      curve: PpMotion.standard,
      padding: widget.padding,
      decoration: BoxDecoration(
        color: widget.color ?? c.surface,
        borderRadius: PpRadii.circular(PpRadii.lg),
        border: Border.all(
          color: widget.highlighted ? c.brandAccent : c.outline,
          width: widget.highlighted ? 3 : 2,
        ),
        boxShadow: widget.highlighted
            ? PpShadows.glow(c.brandAccent)
            : PpShadows.soft(c.shadowInk),
      ),
      child: widget.child,
    );
    if (!tappable) return panel;
    return Semantics(
      button: true,
      label: widget.semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapCancel: () => setState(() => _pressed = false),
        onTapUp: (_) {
          setState(() => _pressed = false);
          final FeedbackService? fb = PpFeedbackScope.maybeOf(context);
          if (fb != null) unawaited(fb.play(Sfx.tap));
          widget.onTap!();
        },
        child: AnimatedScale(
          scale: _pressed ? 0.98 : 1,
          duration: PpMotion.adapt(context, PpMotion.fast),
          curve: PpMotion.standard,
          child: panel,
        ),
      ),
    );
  }
}

/// Pill chip. Selectable chips use the brand colour when [selected].
class PpChip extends StatelessWidget {
  const PpChip({
    super.key,
    required this.label,
    this.icon,
    this.selected = false,
    this.onTap,
    this.color,
    this.semanticLabel,
  });

  final String label;
  final IconData? icon;
  final bool selected;

  /// Null makes the chip static (no 48dp target needed).
  final VoidCallback? onTap;

  /// Custom base colour for unselected chips, e.g. a player colour dot.
  final Color? color;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final c = PpTokens.of(context).colors;
    final Color bg = selected ? c.brandPrimary : (color ?? c.surfaceMuted);
    final Color fg = selected ? c.onBrandPrimary : c.onColor(bg);
    final bool tappable = onTap != null;

    final Widget chip = Container(
      constraints:
          BoxConstraints(minHeight: tappable ? PpSpacing.touchTarget : 36),
      padding: const EdgeInsets.symmetric(
          horizontal: PpSpacing.md, vertical: PpSpacing.xs),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: PpRadii.circular(PpRadii.pill),
        border:
            Border.all(color: selected ? c.brandPrimary : c.outline, width: 2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            ExcludeSemantics(child: Icon(icon, size: 18, color: fg)),
            const SizedBox(width: PpSpacing.xs),
          ],
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: PpTypography.bodySmall.copyWith(color: fg),
            ),
          ),
        ],
      ),
    );

    return Semantics(
      button: tappable,
      selected: selected,
      label: semanticLabel ?? label,
      child: tappable
          ? GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onTap,
              child: chip,
            )
          : chip,
    );
  }
}

/// Section title with optional trailing widget. Announced as a heading.
class PpSectionHeader extends StatelessWidget {
  const PpSectionHeader({super.key, required this.title, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final c = PpTokens.of(context).colors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: PpSpacing.sm),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                title,
                style: PpTypography.titleSmall.copyWith(color: c.textPrimary),
              ),
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// Small round count bubble (unread, players waiting, cards left).
/// Shows "max+" above [max]. Hidden when [count] is 0 and [hideWhenZero] is true.
class PpCountBadge extends StatelessWidget {
  const PpCountBadge({
    super.key,
    required this.count,
    this.color,
    this.max = 99,
    this.hideWhenZero = true,
    this.semanticLabel,
  });

  final int count;
  final Color? color;
  final int max;
  final bool hideWhenZero;

  /// Announced instead of the number when provided (e.g. "3 new").
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    if (count == 0 && hideWhenZero) return const SizedBox.shrink();
    final c = PpTokens.of(context).colors;
    final Color bg = color ?? c.brandSecondary;
    final String text = count > max ? '$max+' : '$count';
    return Semantics(
      label: semanticLabel ?? text,
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: bg,
          borderRadius: PpRadii.circular(PpRadii.pill),
          border: Border.all(color: c.surface, width: 2),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Center(
              widthFactor: 1,
              child: MediaQuery.withNoTextScaling(
                child: Text(
                  text,
                  style: PpTypography.caption
                      .copyWith(color: c.onColor(bg), height: 1.1),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
