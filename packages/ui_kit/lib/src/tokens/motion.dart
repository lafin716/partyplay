import 'package:flutter/widgets.dart';

/// Motion tokens. Respect the OS "reduce motion" setting via [PpMotion.adapt].
abstract final class PpMotion {
  static const Duration fast = Duration(milliseconds: 120);
  static const Duration normal = Duration(milliseconds: 220);
  static const Duration slow = Duration(milliseconds: 400);

  /// Card travel between zones (deal, play, collect).
  static const Duration cardFlight = Duration(milliseconds: 550);

  /// Default easing for most transitions.
  static const Curve standard = Curves.easeOutCubic;

  /// Emphasised easing for elements entering the screen.
  static const Curve emphasized = Cubic(0.2, 0, 0, 1);

  /// Playful overshoot for "pop" entrances and release bounce.
  static const Curve bounce = Curves.easeOutBack;

  /// Scale applied while a bouncy control is pressed.
  static const double pressScale = 0.94;

  /// True when the platform asks for reduced motion.
  static bool reduced(BuildContext context) =>
      MediaQuery.maybeOf(context)?.disableAnimations ?? false;

  /// Returns [duration], or [Duration.zero] when reduce-motion is on.
  static Duration adapt(BuildContext context, Duration duration) =>
      reduced(context) ? Duration.zero : duration;
}
