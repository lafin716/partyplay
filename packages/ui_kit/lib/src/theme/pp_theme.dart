import 'package:flutter/material.dart';

import '../tokens/colors.dart';
import '../tokens/typography.dart';

/// ThemeExtension carrying the colour tokens for the active theme.
///
/// Components read it with [PpTokens.of]. When the app has not installed
/// [PpTheme], the light palette is used so components still render.
@immutable
class PpTokens extends ThemeExtension<PpTokens> {
  const PpTokens({required this.colors});

  final PpColors colors;

  static const PpTokens fallback = PpTokens(colors: PpColors.light);

  static PpTokens of(BuildContext context) =>
      Theme.of(context).extension<PpTokens>() ?? fallback;

  @override
  PpTokens copyWith({PpColors? colors}) =>
      PpTokens(colors: colors ?? this.colors);

  @override
  PpTokens lerp(ThemeExtension<PpTokens>? other, double t) {
    if (other is! PpTokens) return this;
    return t < 0.5 ? this : other;
  }
}

/// Builds Material [ThemeData] from the PartyPlay tokens.
///
/// The app owns branding: it may wrap or customise the returned theme, but
/// ui_kit never hard-codes an app name or logo.
abstract final class PpTheme {
  static ThemeData light() => _build(PpColors.light, Brightness.light);

  static ThemeData dark() => _build(PpColors.dark, Brightness.dark);

  static ThemeData _build(PpColors c, Brightness brightness) {
    final ColorScheme scheme = ColorScheme.fromSeed(
      seedColor: c.brandPrimary,
      brightness: brightness,
    ).copyWith(
      primary: c.brandPrimary,
      onPrimary: c.onBrandPrimary,
      secondary: c.brandSecondary,
      onSecondary: c.onBrandSecondary,
      tertiary: c.brandAccent,
      onTertiary: c.onBrandAccent,
      surface: c.surface,
      onSurface: c.textPrimary,
      error: c.danger,
      onError: c.onDanger,
      outline: c.outlineStrong,
      outlineVariant: c.outline,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: c.backgroundMid,
      canvasColor: c.surface,
      textTheme: PpTypography.textTheme(
          textColor: c.textPrimary, mutedColor: c.textSecondary),
      primaryTextTheme: PpTypography.textTheme(
          textColor: c.textPrimary, mutedColor: c.textSecondary),
      dividerColor: c.outline,
      splashFactory: InkSparkle.splashFactory,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: c.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: PpTypography.titleSmall.copyWith(color: c.textPrimary),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: c.shadowInk,
        contentTextStyle:
            PpTypography.bodySmall.copyWith(color: c.textOnInverse),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      extensions: <ThemeExtension<dynamic>>[PpTokens(colors: c)],
    );
  }
}
