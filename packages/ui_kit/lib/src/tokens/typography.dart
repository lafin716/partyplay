import 'package:flutter/material.dart';

/// Typography tokens built on the bundled OFL font "Jua" (Korean + Latin, rounded).
///
/// Styles carry no colour: components apply colour with `copyWith(color: ...)`.
/// Font family is declared with `package: 'ui_kit'` so apps do not need to
/// register the font themselves and the app works offline.
abstract final class PpTypography {
  static const String fontFamily = 'Jua';
  static const String fontPackage = 'ui_kit';

  /// Named fallbacks for glyphs Jua lacks (Vietnamese diacritics, suits,
  /// arrows, emoji). No such fonts ship with the app, so on devices the
  /// platform's own fallback is used as before; screenshot tests register
  /// host fonts under these names.
  static const List<String> fallback = <String>[
    'PpText',
    'PpSymbols',
    'PpEmoji',
  ];

  static const TextStyle display = TextStyle(
    fontFamily: fontFamily,
    package: fontPackage,
    fontFamilyFallback: fallback,
    fontSize: 44,
    height: 1.15,
    fontWeight: FontWeight.w400,
  );

  static const TextStyle headline = TextStyle(
    fontFamily: fontFamily,
    package: fontPackage,
    fontFamilyFallback: fallback,
    fontSize: 32,
    height: 1.2,
    fontWeight: FontWeight.w400,
  );

  static const TextStyle title = TextStyle(
    fontFamily: fontFamily,
    package: fontPackage,
    fontFamilyFallback: fallback,
    fontSize: 24,
    height: 1.25,
    fontWeight: FontWeight.w400,
  );

  static const TextStyle titleSmall = TextStyle(
    fontFamily: fontFamily,
    package: fontPackage,
    fontFamilyFallback: fallback,
    fontSize: 20,
    height: 1.3,
    fontWeight: FontWeight.w400,
  );

  static const TextStyle body = TextStyle(
    fontFamily: fontFamily,
    package: fontPackage,
    fontFamilyFallback: fallback,
    fontSize: 17,
    height: 1.45,
    fontWeight: FontWeight.w400,
  );

  static const TextStyle bodySmall = TextStyle(
    fontFamily: fontFamily,
    package: fontPackage,
    fontFamilyFallback: fallback,
    fontSize: 15,
    height: 1.4,
    fontWeight: FontWeight.w400,
  );

  /// Buttons, chips, tabs.
  static const TextStyle label = TextStyle(
    fontFamily: fontFamily,
    package: fontPackage,
    fontFamilyFallback: fallback,
    fontSize: 17,
    height: 1.2,
    letterSpacing: 0.2,
    fontWeight: FontWeight.w400,
  );

  static const TextStyle caption = TextStyle(
    fontFamily: fontFamily,
    package: fontPackage,
    fontFamilyFallback: fallback,
    fontSize: 13,
    height: 1.35,
    fontWeight: FontWeight.w400,
  );

  /// Scores, counts, seat numbers. Tabular figures keep columns aligned.
  static const TextStyle number = TextStyle(
    fontFamily: fontFamily,
    package: fontPackage,
    fontFamilyFallback: fallback,
    fontSize: 36,
    height: 1.1,
    fontWeight: FontWeight.w400,
    fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
  );

  static const TextStyle numberSmall = TextStyle(
    fontFamily: fontFamily,
    package: fontPackage,
    fontFamilyFallback: fallback,
    fontSize: 20,
    height: 1.2,
    fontWeight: FontWeight.w400,
    fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
  );

  /// Material [TextTheme] mapping, coloured with [textColor] / [mutedColor].
  static TextTheme textTheme(
      {required Color textColor, required Color mutedColor}) {
    return TextTheme(
      displayLarge: display.copyWith(color: textColor),
      displayMedium: headline.copyWith(color: textColor),
      displaySmall: title.copyWith(color: textColor),
      headlineMedium: title.copyWith(color: textColor),
      headlineSmall: titleSmall.copyWith(color: textColor),
      titleLarge: titleSmall.copyWith(color: textColor),
      titleMedium: body.copyWith(color: textColor),
      titleSmall: bodySmall.copyWith(color: textColor),
      bodyLarge: body.copyWith(color: textColor),
      bodyMedium: bodySmall.copyWith(color: textColor),
      bodySmall: caption.copyWith(color: mutedColor),
      labelLarge: label.copyWith(color: textColor),
      labelMedium: bodySmall.copyWith(color: textColor),
      labelSmall: caption.copyWith(color: mutedColor),
    );
  }
}
