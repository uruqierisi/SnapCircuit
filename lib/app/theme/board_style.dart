import 'package:flutter/material.dart' show Brightness, Color, immutable;

import 'package:snap_circuit/app/theme/tokens/palette.dart';

/// Colours of the puzzle board, tiles, conduits and terminals for one theme
/// (DESIGN_SYSTEM §5, D-044). Painters read only these roles.
///
/// A conduit is drawn as an outer [conduitBand] with an inner [conduitCore]
/// stripe. The band is the tile-facing edge, so its contrast against every
/// tile body is what makes the circuit readable (U-4).
@immutable
class BoardStyle {
  const BoardStyle({
    required this.brightness,
    required this.frame,
    required this.well,
    required this.tileBodies,
    required this.tileNeutral,
    required this.tileLocked,
    required this.tileTop,
    required this.conduitBand,
    required this.conduitCore,
    required this.poweredCore,
    required this.markerIdle,
    required this.lockPlate,
    required this.lockGlyph,
    required this.terminalBody,
    required this.terminalDeep,
    required this.deviceMetal,
    required this.deviceMetalDeep,
    required this.deviceGlass,
    required this.channelColors,
    required this.danger,
  });

  final Brightness brightness;

  /// Raised frame around the board and the recessed well behind tiles.
  final Color frame;
  final Color well;

  /// Decorative tile body colours (light: saturated bodies; dark: rims).
  final List<Color> tileBodies;

  /// Body of empty cells (dark: every tile body).
  final Color tileNeutral;
  final Color tileLocked;

  /// Top of the dark tile gradient.
  final Color tileTop;

  final Color conduitBand;
  final Color conduitCore;

  /// White-hot centre line of a powered conduit.
  final Color poweredCore;

  /// Corner marker of an unpowered tile.
  final Color markerIdle;
  final Color lockPlate;
  final Color lockGlyph;

  /// Power-source housing.
  final Color terminalBody;
  final Color terminalDeep;

  /// Device bodies.
  final Color deviceMetal;
  final Color deviceMetalDeep;
  final Color deviceGlass;

  /// One colour per channel, in channel order (paired with a symbol).
  final List<Color> channelColors;

  /// Short-circuit warning colour.
  final Color danger;

  /// Dark tiles carry a restrained tint of their decorative colour.
  static const double darkTint = 0.12;

  /// The face colour of a tile decorated with [decor] (bottom of its
  /// gradient). Light: the saturated colour; dark: tinted slate.
  Color surfaceFor(Color decor) =>
      isDark ? Color.lerp(tileNeutral, decor, darkTint) ?? tileNeutral : decor;

  /// The top of a tile face decorated with [decor].
  Color surfaceTopFor(Color decor) => isDark
      ? Color.lerp(tileTop, decor, darkTint * 1.3) ?? tileTop
      : Color.lerp(decor, Palette.white, 0.08) ?? decor;

  bool get isDark => brightness == Brightness.dark;

  /// Colour of channel [channel] (wraps for safety).
  Color channel(int channel) => channelColors[channel % channelColors.length];

  /// Tile-facing colour of a conduit powered by [channel]. In dark mode the
  /// channel colour is lifted toward white just enough to keep
  /// [minConduitContrast] against every dark tile surface (U-4).
  Color poweredBand(int channel) =>
      isDark ? _liftFor(this.channel(channel)) : conduitBand;

  /// WCAG 1.4.11 non-text contrast floor for conduits against tiles.
  static const double minConduitContrast = 3;

  /// Every surface a conduit can sit on in this theme.
  List<Color> get conduitSurfaces => [
    for (final b in tileBodies) ...[surfaceFor(b), surfaceTopFor(b)],
    tileNeutral,
    tileTop,
    tileLocked,
  ];

  static final Map<(Color, Brightness), Color> _lifted = {};

  Color _liftFor(Color color) => _lifted.putIfAbsent((color, brightness), () {
    var t = 0.0;
    var lifted = color;
    while (t < 1 &&
        conduitSurfaces.any(
          (s) => contrastRatio(lifted, s) < minConduitContrast,
        )) {
      t += 0.04;
      lifted = Color.lerp(color, Palette.white, t) ?? color;
    }
    return lifted;
  });

  /// WCAG relative-luminance contrast ratio of [a] and [b].
  static double contrastRatio(Color a, Color b) {
    final la = a.computeLuminance();
    final lb = b.computeLuminance();
    final hi = la > lb ? la : lb;
    final lo = la > lb ? lb : la;
    return (hi + 0.05) / (lo + 0.05);
  }

  /// Inner stripe of a conduit powered by [channel].
  Color poweredStripe(int channel) =>
      isDark ? poweredCore : this.channel(channel);

  static const BoardStyle light = BoardStyle(
    brightness: Brightness.light,
    frame: Palette.lightBoardFrame,
    well: Palette.lightBoardWell,
    tileBodies: [
      Palette.green,
      Palette.gold,
      Palette.red,
      Palette.lightTileViolet,
      Palette.lightTileBlue,
      Palette.lightTileOrange,
    ],
    tileNeutral: Palette.lightTile,
    tileLocked: Palette.lightTileLocked,
    tileTop: Palette.lightTile,
    conduitBand: Palette.lightText,
    conduitCore: Palette.white,
    poweredCore: Palette.white,
    markerIdle: Palette.lightText,
    lockPlate: Palette.lightText,
    lockGlyph: Palette.white,
    terminalBody: Palette.terminalTeal,
    terminalDeep: Palette.terminalTealDeep,
    deviceMetal: Palette.steel,
    deviceMetalDeep: Palette.steelDeep,
    deviceGlass: Palette.glass,
    channelColors: Palette.circuitColors,
    danger: Palette.red,
  );

  static const BoardStyle dark = BoardStyle(
    brightness: Brightness.dark,
    frame: Palette.darkBoardFrame,
    well: Palette.darkBoardWell,
    tileBodies: [
      Palette.green,
      Palette.gold,
      Palette.red,
      Palette.violet,
      Palette.electricBlue,
      Palette.orange,
    ],
    tileNeutral: Palette.darkTile,
    tileLocked: Palette.darkTileLocked,
    tileTop: Palette.darkTileTop,
    conduitBand: Palette.darkText,
    conduitCore: Palette.darkText,
    poweredCore: Palette.white,
    markerIdle: Palette.darkTextMuted,
    lockPlate: Palette.darkSurfaceRaised,
    lockGlyph: Palette.darkText,
    terminalBody: Palette.terminalTeal,
    terminalDeep: Palette.terminalTealDeep,
    deviceMetal: Palette.steel,
    deviceMetalDeep: Palette.steelDeep,
    deviceGlass: Palette.glass,
    channelColors: Palette.circuitColors,
    danger: Palette.red,
  );

  /// The style for [brightness] (the board follows the app theme).
  static BoardStyle forBrightness(Brightness brightness) =>
      brightness == Brightness.dark ? dark : light;
}
