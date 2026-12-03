import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/pp_theme.dart';
import '../tokens/motion.dart';
import '../tokens/spacing.dart';

/// Three bouncing player-coloured dots. Stops animating under reduce-motion.
class PpLoading extends StatefulWidget {
  const PpLoading({super.key, this.semanticLabel, this.size = 48});

  /// Announced while loading, e.g. "Loading".
  final String? semanticLabel;
  final double size;

  @override
  State<PpLoading> createState() => _PpLoadingState();
}

class _PpLoadingState extends State<PpLoading>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (PpMotion.reduced(context)) {
      _ctrl.stop();
    } else if (!_ctrl.isAnimating) {
      _ctrl.repeat();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = PpTokens.of(context).colors;
    final double dot = (widget.size - 2 * PpSpacing.xs) / 3;
    return Semantics(
      label: widget.semanticLabel,
      liveRegion: true,
      child: SizedBox(
        height: widget.size,
        width: widget.size,
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (BuildContext context, Widget? child) {
            return Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                for (int i = 0; i < 3; i++) ...<Widget>[
                  if (i > 0) const SizedBox(width: PpSpacing.xs),
                  Transform.translate(
                    offset: Offset(0, -dot * _lift(i)),
                    child: Container(
                      width: dot,
                      height: dot,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: c.players[i * 3 % c.players.length],
                      ),
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  double _lift(int index) {
    if (PpMotion.reduced(context)) return 0;
    final double phase = (_ctrl.value + index * 0.18) % 1.0;
    return math.max(0, math.sin(phase * 2 * math.pi));
  }
}
