import 'dart:async';

import 'package:flutter/material.dart';

import '../feedback/feedback_scope.dart';
import '../feedback/feedback_service.dart';
import '../theme/pp_theme.dart';
import '../tokens/motion.dart';
import '../tokens/spacing.dart';
import '../tokens/typography.dart';

/// Oversized round button for the one action a screen wants (e.g. "Draw", "Ready").
/// Optional gentle pulse draws attention; it stops under reduce-motion.
class PpBigTapButton extends StatefulWidget {
  const PpBigTapButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.semanticLabel,
    this.color,
    this.pulse = false,
    this.size = 120,
    this.haptic = Haptic.heavy,
    this.sound = Sfx.tap,
    this.feedback,
  }) : assert(size >= 96, 'Big tap button must be at least 96dp');

  final String label;

  /// Null disables the button.
  final VoidCallback? onPressed;

  /// Announced instead of [label] when given.
  final String? semanticLabel;

  /// Fill colour; defaults to the brand secondary colour.
  final Color? color;
  final bool pulse;
  final double size;
  final Haptic? haptic;
  final Sfx? sound;
  final FeedbackService? feedback;

  @override
  State<PpBigTapButton> createState() => _PpBigTapButtonState();
}

class _PpBigTapButtonState extends State<PpBigTapButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );
  bool _pressed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncPulse();
  }

  @override
  void didUpdateWidget(covariant PpBigTapButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncPulse();
  }

  void _syncPulse() {
    if (widget.pulse && !PpMotion.reduced(context)) {
      if (!_pulse.isAnimating) _pulse.repeat(reverse: true);
    } else {
      _pulse
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  void _handleTap() {
    final FeedbackService? fb =
        widget.feedback ?? PpFeedbackScope.maybeOf(context);
    if (fb != null) {
      if (widget.haptic != null) unawaited(fb.haptic(widget.haptic!));
      if (widget.sound != null) unawaited(fb.play(widget.sound!));
    }
    widget.onPressed!();
  }

  @override
  Widget build(BuildContext context) {
    final c = PpTokens.of(context).colors;
    final bool enabled = widget.onPressed != null;
    final Color fill = widget.color ?? c.brandSecondary;
    final Color edge = Color.lerp(fill, c.shadowInk, 0.35)!;
    final Color text = c.onColor(fill);

    final Widget core = Container(
      width: widget.size,
      height: widget.size,
      padding: const EdgeInsets.all(PpSpacing.md),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: fill,
        border: Border.all(color: c.surface, width: 3),
        boxShadow: _pressed ? null : PpShadows.chunky(edge),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          widget.label,
          textAlign: TextAlign.center,
          style: PpTypography.titleSmall.copyWith(color: text, height: 1.1),
        ),
      ),
    );

    final Widget pulsing = widget.pulse
        ? AnimatedBuilder(
            animation: _pulse,
            builder: (BuildContext context, Widget? child) =>
                Transform.scale(scale: 1 + 0.04 * _pulse.value, child: child),
            child: core,
          )
        : core;

    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.semanticLabel ?? widget.label,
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
                    _handleTap();
                  }
                : null,
            child: AnimatedScale(
              scale: _pressed ? PpMotion.pressScale : 1,
              duration: PpMotion.adapt(context, PpMotion.fast),
              curve: PpMotion.bounce,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: pulsing,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
