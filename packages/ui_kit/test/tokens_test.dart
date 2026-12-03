import 'dart:ui' show Color;

import 'package:flutter/material.dart' show Colors;
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

void main() {
  final Map<String, PpColors> palettes = <String, PpColors>{
    'light': PpColors.light,
    'dark': PpColors.dark,
  };

  group('WCAG contrast (text 4.5:1, graphics 3:1)', () {
    for (final MapEntry<String, PpColors> entry in palettes.entries) {
      final String name = entry.key;
      final PpColors c = entry.value;

      test('$name: body and muted text on every surface', () {
        final List<Color> surfaces = <Color>[
          c.surface,
          c.surfaceAlt,
          c.surfaceMuted,
          c.backgroundTop,
          c.backgroundMid,
          c.backgroundBottom,
        ];
        for (final Color bg in surfaces) {
          expect(contrastRatio(c.textPrimary, bg), greaterThanOrEqualTo(4.5),
              reason: '$name textPrimary on $bg');
          expect(contrastRatio(c.textSecondary, bg), greaterThanOrEqualTo(4.5),
              reason: '$name textSecondary on $bg');
          expect(contrastRatio(c.textMuted, bg), greaterThanOrEqualTo(4.5),
              reason: '$name textMuted on $bg');
        }
      });

      test('$name: on-colour pairs for filled components', () {
        final List<(Color, Color)> pairs = <(Color, Color)>[
          (c.onBrandPrimary, c.brandPrimary),
          (c.onBrandSecondary, c.brandSecondary),
          (c.onBrandAccent, c.brandAccent),
          (c.onSuccess, c.success),
          (c.onWarning, c.warning),
          (c.onDanger, c.danger),
        ];
        for (final (Color fg, Color bg) in pairs) {
          expect(contrastRatio(fg, bg), greaterThanOrEqualTo(4.5),
              reason: '$name ${fg.toString()} on ${bg.toString()}');
        }
      });

      test('$name: status and connection colours are visible as graphics', () {
        for (final Color status in <Color>[
          c.connected,
          c.reconnecting,
          c.disconnected,
          c.success
        ]) {
          expect(contrastRatio(status, c.surface), greaterThanOrEqualTo(3),
              reason: '$name status on surface');
        }
      });

      test('$name: eight distinct player colours, each usable on white or ink',
          () {
        expect(c.players, hasLength(8));
        expect(c.players.toSet(), hasLength(8));
        for (final Color p in c.players) {
          final double best =
              contrastRatio(p, Colors.white) > contrastRatio(p, c.shadowInk)
                  ? contrastRatio(p, Colors.white)
                  : contrastRatio(p, c.shadowInk);
          expect(best, greaterThanOrEqualTo(3),
              reason: '$name player colour $p');
        }
      });

      test('$name: onColor picks a readable foreground', () {
        for (final Color p in c.players) {
          expect(contrastRatio(c.onColor(p), p), greaterThanOrEqualTo(3));
        }
      });
    }
  });

  test('playerColor wraps around the palette', () {
    expect(PpColors.light.playerColor(0), PpColors.light.players[0]);
    expect(PpColors.light.playerColor(8), PpColors.light.players[0]);
    expect(PpColors.light.playerColor(9), PpColors.light.players[1]);
  });

  test('spacing, radii and touch target follow the 4pt grid', () {
    for (final double v in <double>[
      PpSpacing.xs,
      PpSpacing.sm,
      PpSpacing.md,
      PpSpacing.lg,
      PpSpacing.xl,
      PpSpacing.xxl,
      PpSpacing.xxxl,
      PpSpacing.huge,
    ]) {
      expect(v % 4, 0, reason: 'spacing $v is not a multiple of 4');
    }
    expect(PpSpacing.touchTarget, greaterThanOrEqualTo(48));
  });

  test('contrastRatio is symmetric and black on white is 21:1', () {
    expect(contrastRatio(const Color(0xFF000000), const Color(0xFFFFFFFF)),
        closeTo(21, 0.01));
    expect(
      contrastRatio(const Color(0xFF1E1338), const Color(0xFFFFFFFF)),
      contrastRatio(const Color(0xFFFFFFFF), const Color(0xFF1E1338)),
    );
  });
}
