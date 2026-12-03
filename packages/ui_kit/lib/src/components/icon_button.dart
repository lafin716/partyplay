import 'dart:async';

import 'package:flutter/material.dart';

import '../feedback/feedback_scope.dart';
import '../feedback/feedback_service.dart';
import '../theme/pp_theme.dart';
import '../tokens/motion.dart';
import '../tokens/spacing.dart';

/// Looks for [PpIconButton].
enum PpIconButtonVariant {
  /// Filled circle on the surface colour (default).
  tonal,

  /// No background, icon only.
  ghost,
}

/// Round, bouncy icon-only button. [semanticLabel] is required (screen readers).
///
/// Size is clamped to at least [PpSpacing.touchTarget] (48dp).
class PpIconButton extends StatefulWidget {
  const PpIconButton({
    super.key,
    required this.icon,
    required this.semanticLabel,
    required this.onPressed,
    this.variant = PpIconButtonVariant.tonal,
    this.size = PpSpacing.touchTarget,
    this.haptic = Haptic.selection,
    this.sound = Sfx.tap,
    this.feedback,
  }) : assert(size >= PpSpacing.touchTarget, 'Touch target must be >= 48dp');

  final IconData icon;
  final String semanticLabel;

  /// Null disables the button.
  final VoidCallback? onPressed;
  final PpIconButtonVariant variant;
  final double size;
  final Haptic? haptic;
  final Sfx? sound;
  final FeedbackService? feedback;

  @override
  State<PpIconButton> createState() => _PpIconButtonState();
}

class _PpIconButtonState extends State<PpIconButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final colors = PpTokens.of(context).colors;
    final bool enabled = widget.onPressed != null;
    final bool ghost = widget.variant == PpIconButtonVariant.ghost;
    final Color fg = ghost ? colors.textPrimary : colors.brandPrimary;

    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.semanticLabel,
      child: ExcludeSemantics(
        child: Opacity(
          opacity: enabled ? 1 : 0.45,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
            onTapCancel:
                enabled ? () => setState(() => _pressed = false) : null,
            onTapUp: enabled
                ? (_) {
                    setState(() => _pressed = false);
                    final FeedbackService? fb =
                        widget.feedback ?? PpFeedbackScope.maybeOf(context);
                    if (fb != null) {
                      if (widget.haptic != null) {
                        unawaited(fb.haptic(widget.haptic!));
                      }
                      if (widget.sound != null) {
                        unawaited(fb.play(widget.sound!));
                      }
                    }
                    widget.onPressed!();
                  }
                : null,
            child: AnimatedScale(
              scale: _pressed ? PpMotion.pressScale : 1,
              duration: PpMotion.adapt(context, PpMotion.fast),
              curve: PpMotion.bounce,
              child: Container(
                width: widget.size,
                height: widget.size,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: ghost ? Colors.transparent : colors.surface,
                  border: ghost
                      ? null
                      : Border.all(color: colors.outline, width: 2),
                  boxShadow: ghost ? null : PpShadows.soft(colors.shadowInk),
                ),
                child: Icon(widget.icon, color: fg, size: widget.size * 0.5),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
