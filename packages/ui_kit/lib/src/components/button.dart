import 'dart:async';

import 'package:flutter/material.dart';

import '../feedback/feedback_scope.dart';
import '../feedback/feedback_service.dart';
import '../theme/pp_theme.dart';
import '../tokens/colors.dart';
import '../tokens/motion.dart';
import '../tokens/spacing.dart';
import '../tokens/typography.dart';

/// Visual variants for [PpButton].
enum PpButtonVariant { primary, secondary, ghost, danger }

/// Chunky, bouncy, rounded button.
///
/// - Press: scales to [PpMotion.pressScale] and loses its bottom "edge" shadow.
/// - Haptic + sound fire on tap-up through [FeedbackService] (explicit or from [PpFeedbackScope]).
/// - [loading]: shows a spinner and ignores taps. [onPressed] null = disabled.
/// - Minimum height 52 (64 when [large]); grows with text scale, never clips.
///
/// ```dart
/// PpButton(label: '시작', onPressed: start, large: true, icon: Icons.play_arrow_rounded)
/// ```
/// Strings are always supplied by the caller.
class PpButton extends StatefulWidget {
  const PpButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = PpButtonVariant.primary,
    this.large = false,
    this.loading = false,
    this.icon,
    this.fullWidth = false,
    this.semanticLabel,
    this.haptic = Haptic.light,
    this.sound = Sfx.tap,
    this.feedback,
  });

  final String label;

  /// Null disables the button.
  final VoidCallback? onPressed;
  final PpButtonVariant variant;
  final bool large;
  final bool loading;
  final IconData? icon;

  /// Stretch to the parent's width (needs bounded width).
  final bool fullWidth;

  /// Overrides [label] for screen readers.
  final String? semanticLabel;

  /// Haptic on tap. Null skips haptics.
  final Haptic? haptic;

  /// Sound on tap. Null skips sound.
  final Sfx? sound;

  /// Explicit service; defaults to the nearest [PpFeedbackScope].
  final FeedbackService? feedback;

  @override
  State<PpButton> createState() => _PpButtonState();
}

class _PpButtonState extends State<PpButton> {
  bool _pressed = false;

  bool get _enabled => widget.onPressed != null && !widget.loading;

  void _fire(BuildContext context) {
    final FeedbackService? fb =
        widget.feedback ?? PpFeedbackScope.maybeOf(context);
    if (fb == null) return;
    if (widget.haptic != null) unawaited(fb.haptic(widget.haptic!));
    if (widget.sound != null) unawaited(fb.play(widget.sound!));
  }

  @override
  Widget build(BuildContext context) {
    final PpColors c = PpTokens.of(context).colors;
    final _Look look = _Look.of(widget.variant, c);
    final bool down = _pressed && _enabled;
    final double minHeight = widget.large ? 64 : 52;

    final Widget? leading = widget.loading
        ? SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 3, color: look.fg),
          )
        : (widget.icon != null
            ? Icon(widget.icon, color: look.fg, size: widget.large ? 28 : 22)
            : null);

    final Widget text = Flexible(
      child: Text(
        widget.label,
        textAlign: TextAlign.center,
        overflow: TextOverflow.ellipsis,
        maxLines: 2,
        style: (widget.large ? PpTypography.title : PpTypography.label)
            .copyWith(color: look.fg),
      ),
    );

    final Widget row = Row(
      mainAxisSize: widget.fullWidth ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        if (leading != null) ...<Widget>[
          leading,
          const SizedBox(width: PpSpacing.sm)
        ],
        text,
      ],
    );

    final Widget body = AnimatedScale(
      scale: down ? PpMotion.pressScale : 1.0,
      duration: PpMotion.adapt(context, PpMotion.fast),
      curve: PpMotion.bounce,
      child: AnimatedContainer(
        duration: PpMotion.adapt(context, PpMotion.fast),
        curve: PpMotion.standard,
        constraints: BoxConstraints(minHeight: minHeight, minWidth: 96),
        padding: EdgeInsets.symmetric(
          horizontal: widget.large ? PpSpacing.xl : PpSpacing.lg,
          vertical: PpSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: look.bg,
          borderRadius: PpRadii.circular(PpRadii.pill),
          border: look.border == null
              ? null
              : Border.all(color: look.border!, width: 2),
          boxShadow:
              (look.edge == null || down) ? null : PpShadows.chunky(look.edge!),
        ),
        child: Center(child: row),
      ),
    );

    return Semantics(
      button: true,
      enabled: _enabled,
      label: widget.semanticLabel ?? widget.label,
      child: Opacity(
        opacity: widget.onPressed == null ? 0.45 : 1.0,
        child: Padding(
          // Keep chunky edge visible inside parents that clip.
          padding: const EdgeInsets.only(bottom: 5),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: _enabled ? (_) => setState(() => _pressed = true) : null,
            onTapCancel:
                _enabled ? () => setState(() => _pressed = false) : null,
            onTapUp: _enabled
                ? (_) {
                    setState(() => _pressed = false);
                    _fire(context);
                    widget.onPressed!();
                  }
                : null,
            child: ExcludeSemantics(
              child: widget.fullWidth
                  ? SizedBox(width: double.infinity, child: body)
                  : body,
            ),
          ),
        ),
      ),
    );
  }
}

class _Look {
  const _Look({required this.bg, required this.fg, this.edge, this.border});

  final Color bg;
  final Color fg;
  final Color? edge;
  final Color? border;

  static _Look of(PpButtonVariant v, PpColors c) {
    switch (v) {
      case PpButtonVariant.primary:
        return _Look(
            bg: c.brandPrimary,
            fg: c.onBrandPrimary,
            edge: Color.lerp(c.brandPrimary, c.shadowInk, 0.35));
      case PpButtonVariant.secondary:
        return _Look(
            bg: c.brandSecondary,
            fg: c.onBrandSecondary,
            edge: Color.lerp(c.brandSecondary, c.shadowInk, 0.3));
      case PpButtonVariant.ghost:
        return _Look(bg: c.surface, fg: c.brandPrimary, border: c.brandPrimary);
      case PpButtonVariant.danger:
        return _Look(
            bg: c.danger,
            fg: c.onDanger,
            edge: Color.lerp(c.danger, c.shadowInk, 0.35));
    }
  }
}
