import 'package:flutter/material.dart';

import '../theme/pp_theme.dart';

/// Full-bleed gradient with a faint dot pattern. Put it at the root of a screen.
class PpBackground extends StatelessWidget {
  const PpBackground({super.key, required this.child, this.dotSpacing = 28});

  final Widget child;

  /// Distance between pattern dots in logical pixels.
  final double dotSpacing;

  @override
  Widget build(BuildContext context) {
    final c = PpTokens.of(context).colors;
    return DecoratedBox(
      decoration: BoxDecoration(gradient: c.backgroundGradient),
      child: CustomPaint(
        painter: _DotPatternPainter(color: c.patternDot, spacing: dotSpacing),
        child: child,
      ),
    );
  }
}

class _DotPatternPainter extends CustomPainter {
  const _DotPatternPainter({required this.color, required this.spacing});

  final Color color;
  final double spacing;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()..color = color;
    for (double y = spacing / 2; y < size.height; y += spacing) {
      for (double x = spacing / 2; x < size.width; x += spacing) {
        canvas.drawCircle(Offset(x, y), 1.6, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DotPatternPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.spacing != spacing;
}
