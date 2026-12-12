import 'package:flutter/painting.dart';

/// Raw colour palette. Widgets must NOT use these directly; use the semantic
/// roles in `SnapColors` (via `context.snapColors`) or `ColorScheme`.
///
/// Sources (see docs/DESIGN_SYSTEM.md §2):
/// * [brand]: approved brand package (`design-references/branding/README.txt`).
/// * [accent] and V5 neutrals: `design-references/screenshots/README.txt`.
/// * `sampled`: measured from V5 screenshots (colour-quantised, ±3 per channel).
/// * `derived`: computed for accessibility contrast (D-023).
abstract final class Palette {
  // Brand (exact).
  /// Fully transparent (the Flame board draws over the screen background).
  static const Color transparent = Color(0x00000000);

  static const Color electricBlue = Color(0xFF0066FF);
  static const Color midnightNavy = Color(0xFF080F1E);
  static const Color white = Color(0xFFFFFFFF);
  static const Color black = Color(0xFF000000);

  // V5 accents (exact).
  static const Color gold = Color(0xFFFFD500);
  static const Color orange = Color(0xFFFF5700);
  static const Color green = Color(0xFF20D953);
  static const Color red = Color(0xFFFF3045);
  static const Color violet = Color(0xFF873BFF);

  // V5 light neutrals.
  static const Color lightBackground = Color(0xFFF3F4EF); // exact
  static const Color lightText = Color(0xFF16242E); // exact
  static const Color lightSurface = Color(0xFFFCFCF8); // sampled
  static const Color lightSurfaceSunken = Color(0xFFE4E8E4); // sampled
  static const Color lightTile = Color(0xFFF0F0EC); // sampled
  static const Color lightBorder = Color(0xFFC8D0CC); // sampled
  static const Color lightTextMuted = Color(0xFF546068); // sampled

  // V5 dark neutrals.
  static const Color darkBackground = Color(0xFF111923); // exact
  static const Color darkText = Color(0xFFF7FAF7); // exact
  static const Color darkSurface = Color(0xFF202C38); // sampled
  static const Color darkSurfaceRaised = Color(0xFF283848); // sampled
  static const Color darkBoardWell = Color(0xFF0C1820); // sampled
  static const Color darkTile = Color(0xFF182434); // sampled
  static const Color darkTileEdge = Color(0xFF304054); // sampled
  static const Color darkTextMuted = Color(0xFFA0B4C4); // sampled
  static const Color darkDangerSurface = Color(0xFFB42034); // sampled

  // Board art (Phase 5, D-044). Light tile bodies keep the V5 accents where
  // they already meet 3:1 against the conduit ink; violet, blue and orange
  // are lifted slightly so every body clears 3:1 (DESIGN_SYSTEM §5).
  static const Color lightTileViolet = Color(0xFF9554FF); // derived
  static const Color lightTileBlue = Color(0xFF2E7BFF); // derived
  static const Color lightTileOrange = Color(0xFFFF6A1A); // derived
  static const Color lightTileLocked = Color(0xFF8796A3); // derived
  static const Color lightBoardFrame = Color(0xFFCFD6D2); // sampled
  static const Color lightBoardWell = Color(0xFF5E6A6E); // sampled
  static const Color darkBoardFrame = Color(0xFF1B2733); // sampled
  static const Color darkTileTop = Color(0xFF223040); // sampled
  static const Color darkTileLocked = Color(0xFF2B3846); // derived
  static const Color terminalTeal = Color(0xFF2EC4B6); // derived
  static const Color terminalTealDeep = Color(0xFF14786F); // derived
  static const Color steel = Color(0xFF9AA8B4); // derived
  static const Color steelDeep = Color(0xFF5B6A77); // derived
  static const Color glass = Color(0xFFDDEBF5); // derived

  // Accessible link/text variants of the brand blue.
  static const Color blueOnLight = Color(0xFF0052CC); // derived
  static const Color blueOnDark = Color(0xFF5C9DFF); // derived

  /// Source/power colours available to circuits, in assignment order.
  static const List<Color> circuitColors = [
    electricBlue,
    green,
    orange,
    violet,
    gold,
    red,
  ];
}
