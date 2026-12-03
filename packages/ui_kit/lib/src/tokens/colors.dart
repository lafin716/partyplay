import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Colour tokens. Two instances exist: [light] and [dark].
///
/// Every text/background pair used by components is designed to meet WCAG AA
/// (4.5:1 for text, 3:1 for graphics). `test/tokens_test.dart` enforces this.
/// Brand names are never stored here: the app owns branding.
@immutable
class PpColors {
  const PpColors({
    required this.brandPrimary,
    required this.onBrandPrimary,
    required this.brandSecondary,
    required this.onBrandSecondary,
    required this.brandAccent,
    required this.onBrandAccent,
    required this.backgroundTop,
    required this.backgroundMid,
    required this.backgroundBottom,
    required this.patternDot,
    required this.surface,
    required this.surfaceAlt,
    required this.surfaceMuted,
    required this.outline,
    required this.outlineStrong,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.textOnInverse,
    required this.success,
    required this.onSuccess,
    required this.warning,
    required this.onWarning,
    required this.danger,
    required this.onDanger,
    required this.connected,
    required this.reconnecting,
    required this.disconnected,
    required this.players,
    required this.cardRed,
    required this.cardBlack,
    required this.cardFace,
    required this.cardBackA,
    required this.cardBackB,
    required this.joker,
    required this.scrim,
    required this.shadowInk,
  });

  /// Light palette (default).
  static const PpColors light = PpColors(
    brandPrimary: Color(0xFF6A2EE8),
    onBrandPrimary: Color(0xFFFFFFFF),
    brandSecondary: Color(0xFFFF5C8A),
    onBrandSecondary: Color(0xFF1E1338),
    brandAccent: Color(0xFFFFC83D),
    onBrandAccent: Color(0xFF1E1338),
    backgroundTop: Color(0xFFFFF1E6),
    backgroundMid: Color(0xFFF4EEFF),
    backgroundBottom: Color(0xFFE6F4FF),
    patternDot: Color(0x1A6A2EE8),
    surface: Color(0xFFFFFFFF),
    surfaceAlt: Color(0xFFFBF9FF),
    surfaceMuted: Color(0xFFF0EAFB),
    outline: Color(0xFFDCD2F2),
    outlineStrong: Color(0xFF9C8BC4),
    textPrimary: Color(0xFF1E1338),
    textSecondary: Color(0xFF5A4E7A),
    textMuted: Color(0xFF6B6288),
    textOnInverse: Color(0xFFFFFFFF),
    success: Color(0xFF0B7F4D),
    onSuccess: Color(0xFFFFFFFF),
    warning: Color(0xFFF5B000),
    onWarning: Color(0xFF1E1338),
    danger: Color(0xFFD92D3F),
    onDanger: Color(0xFFFFFFFF),
    connected: Color(0xFF0B7F4D),
    reconnecting: Color(0xFFB86E00),
    disconnected: Color(0xFFD92D3F),
    players: <Color>[
      Color(0xFFFF6B5B), // coral
      Color(0xFFFF9A1F), // orange
      Color(0xFF2BAA5A), // green
      Color(0xFF12A7B5), // teal
      Color(0xFF3B6FF0), // blue
      Color(0xFF8A4DDB), // violet
      Color(0xFFF0508F), // pink
      Color(0xFF9C6B3F), // brown
    ],
    cardRed: Color(0xFFD7263D),
    cardBlack: Color(0xFF1E1338),
    cardFace: Color(0xFFFFFFFF),
    cardBackA: Color(0xFF6A2EE8),
    cardBackB: Color(0xFFFF5C8A),
    joker: Color(0xFF8A4DDB),
    scrim: Color(0x661E1338),
    shadowInk: Color(0xFF1E1338),
  );

  /// Dark palette (optional theme).
  static const PpColors dark = PpColors(
    brandPrimary: Color(0xFFB59CFF),
    onBrandPrimary: Color(0xFF1E1338),
    brandSecondary: Color(0xFFFF7BA3),
    onBrandSecondary: Color(0xFF1E1338),
    brandAccent: Color(0xFFFFD35C),
    onBrandAccent: Color(0xFF1E1338),
    backgroundTop: Color(0xFF2A1B3D),
    backgroundMid: Color(0xFF1B1433),
    backgroundBottom: Color(0xFF101A33),
    patternDot: Color(0x1FFFFFFF),
    surface: Color(0xFF281F45),
    surfaceAlt: Color(0xFF322858),
    surfaceMuted: Color(0xFF3A3062),
    outline: Color(0xFF4D4278),
    outlineStrong: Color(0xFF8E80BA),
    textPrimary: Color(0xFFF7F4FF),
    textSecondary: Color(0xFFC9BFEA),
    textMuted: Color(0xFFABA0CF),
    textOnInverse: Color(0xFF1E1338),
    success: Color(0xFF5FD39A),
    onSuccess: Color(0xFF0B2A1B),
    warning: Color(0xFFFFCB4D),
    onWarning: Color(0xFF2A1D00),
    danger: Color(0xFFFF7A86),
    onDanger: Color(0xFF3A0A10),
    connected: Color(0xFF5FD39A),
    reconnecting: Color(0xFFFFCB4D),
    disconnected: Color(0xFFFF7A86),
    players: <Color>[
      Color(0xFFFF8A7D),
      Color(0xFFFFB35C),
      Color(0xFF5FD39A),
      Color(0xFF5ED3DE),
      Color(0xFF8DB0FF),
      Color(0xFFB59CFF),
      Color(0xFFFF8CBA),
      Color(0xFFC9A07A),
    ],
    cardRed: Color(0xFFFF6B7D),
    cardBlack: Color(0xFFF7F4FF),
    cardFace: Color(0xFF322858),
    cardBackA: Color(0xFF8A62F5),
    cardBackB: Color(0xFFFF7BA3),
    joker: Color(0xFFB59CFF),
    scrim: Color(0x99000000),
    shadowInk: Color(0xFF000000),
  );

  // Brand
  final Color brandPrimary;
  final Color onBrandPrimary;
  final Color brandSecondary;
  final Color onBrandSecondary;
  final Color brandAccent;
  final Color onBrandAccent;

  // Background gradient (top -> bottom) and subtle pattern dots.
  final Color backgroundTop;
  final Color backgroundMid;
  final Color backgroundBottom;
  final Color patternDot;

  // Surfaces and lines.
  final Color surface;
  final Color surfaceAlt;
  final Color surfaceMuted;
  final Color outline;
  final Color outlineStrong;

  // Text.
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color textOnInverse;

  // Status.
  final Color success;
  final Color onSuccess;
  final Color warning;
  final Color onWarning;
  final Color danger;
  final Color onDanger;

  // Connection state.
  final Color connected;
  final Color reconnecting;
  final Color disconnected;

  /// Eight distinct player colours (index = avatarId % 8).
  final List<Color> players;

  // Playing cards.
  final Color cardRed;
  final Color cardBlack;
  final Color cardFace;
  final Color cardBackA;
  final Color cardBackB;
  final Color joker;

  /// Modal scrim.
  final Color scrim;

  /// Base ink used for chunky shadows (pressed depth) and soft shadows.
  final Color shadowInk;

  /// Background gradient used by [PpBackground].
  LinearGradient get backgroundGradient => LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: <Color>[backgroundTop, backgroundMid, backgroundBottom],
        stops: const <double>[0, 0.5, 1],
      );

  /// Player colour for [avatarId] (wraps around 8 colours).
  Color playerColor(int avatarId) => players[avatarId % players.length];

  /// Best readable foreground (ink or white) for content drawn on [background].
  Color onColor(Color background) {
    return contrastRatio(textPrimary, background) >=
            contrastRatio(textOnInverse, background)
        ? textPrimary
        : textOnInverse;
  }
}

/// WCAG 2.x contrast ratio between two opaque colours.
double contrastRatio(Color a, Color b) {
  final double la = relativeLuminance(a);
  final double lb = relativeLuminance(b);
  final double hi = la > lb ? la : lb;
  final double lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

/// WCAG relative luminance of an sRGB colour.
double relativeLuminance(Color c) {
  double lin(double v) =>
      v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  final double r = lin(c.r);
  final double g = lin(c.g);
  final double b = lin(c.b);
  return 0.2126 * r + 0.7152 * g + 0.0722 * b;
}
