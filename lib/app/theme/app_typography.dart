import 'package:flutter/material.dart';

/// Font families bundled in `assets/fonts/` (SIL OFL 1.1, D-021).
abstract final class FontFamilies {
  /// Interface text: menus, settings, descriptions, buttons.
  static const String body = 'SpaceGrotesk';

  /// Display: headings, level numbers, scores, counters.
  static const String display = 'BarlowCondensed';
}

/// Typography hierarchy (docs/DESIGN_SYSTEM.md §3).
abstract final class AppTypography {
  /// Builds the Material text theme: Space Grotesk throughout, with
  /// display/headline roles in Barlow Condensed Bold.
  static TextTheme textTheme(Color color) {
    const display = TextStyle(
      fontFamily: FontFamilies.display,
      fontWeight: FontWeight.w700,
      height: 1.0,
    );
    final base = Typography.material2021().englishLike.apply(
      fontFamily: FontFamilies.body,
      bodyColor: color,
      displayColor: color,
    );
    return base.copyWith(
      displayLarge: display.copyWith(fontSize: 72, color: color),
      displayMedium: display.copyWith(fontSize: 56, color: color),
      displaySmall: display.copyWith(fontSize: 44, color: color),
      headlineLarge: display.copyWith(fontSize: 36, color: color),
      headlineMedium: display.copyWith(fontSize: 30, color: color),
      headlineSmall: display.copyWith(fontSize: 24, color: color),
      titleLarge: base.titleLarge?.copyWith(fontWeight: FontWeight.w700),
      titleMedium: base.titleMedium?.copyWith(fontWeight: FontWeight.w700),
      labelLarge: base.labelLarge?.copyWith(fontWeight: FontWeight.w700),
    );
  }

  /// Large tabular numerals (moves left, level number, score).
  static const TextStyle numeral = TextStyle(
    fontFamily: FontFamilies.display,
    fontWeight: FontWeight.w700,
    fontSize: 40,
    height: 1.0,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  /// Small uppercase HUD labels ("MOVES LEFT", "POWER DEVICES").
  static const TextStyle hudLabel = TextStyle(
    fontFamily: FontFamilies.body,
    fontWeight: FontWeight.w700,
    fontSize: 11,
    letterSpacing: 0.8,
  );
}
