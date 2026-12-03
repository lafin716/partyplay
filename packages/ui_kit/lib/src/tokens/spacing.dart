import 'package:flutter/material.dart';

/// Spacing on a 4pt scale. Use these instead of raw numbers.
abstract final class PpSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 48;
  static const double huge = 64;

  /// Minimum interactive target size (Material/WCAG guidance: 48dp).
  static const double touchTarget = 48;
}

/// Corner radii. Party style = chunky, rounded shapes.
abstract final class PpRadii {
  static const double sm = 10;
  static const double md = 16;
  static const double lg = 22;
  static const double xl = 28;
  static const double pill = 999;

  static BorderRadius circular(double radius) => BorderRadius.circular(radius);
}

/// Elevation shadows. Chunky "pressed depth" shadows are built per colour.
abstract final class PpShadows {
  /// Subtle lift for cards on the gradient background.
  static List<BoxShadow> soft(Color ink) => <BoxShadow>[
        BoxShadow(
            color: ink.withValues(alpha: 0.10),
            blurRadius: 12,
            offset: const Offset(0, 4)),
      ];

  /// Stronger lift for modals, dragged cards and focused panels.
  static List<BoxShadow> lifted(Color ink) => <BoxShadow>[
        BoxShadow(
            color: ink.withValues(alpha: 0.18),
            blurRadius: 24,
            offset: const Offset(0, 10)),
      ];

  /// Solid bottom edge ("chunky" button depth). Disappears when pressed.
  static List<BoxShadow> chunky(Color edge, {double depth = 5}) => <BoxShadow>[
        BoxShadow(color: edge, blurRadius: 0, offset: Offset(0, depth)),
      ];

  /// Coloured glow for highlighted items (turn ring, selected card).
  static List<BoxShadow> glow(Color color) => <BoxShadow>[
        BoxShadow(
            color: color.withValues(alpha: 0.45),
            blurRadius: 18,
            spreadRadius: 2),
      ];
}
