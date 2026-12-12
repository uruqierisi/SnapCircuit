import 'package:flutter/material.dart';

import 'package:snap_circuit/app/theme/tokens/palette.dart';

/// Semantic colour roles for SNAP CIRCUIT, defined separately for Light and
/// Dark (dark is designed, not inverted). Access with `context.snapColors`.
@immutable
class SnapColors extends ThemeExtension<SnapColors> {
  const SnapColors({
    required this.background,
    required this.surface,
    required this.surfaceRaised,
    required this.boardWell,
    required this.tile,
    required this.tileEdge,
    required this.border,
    required this.textPrimary,
    required this.textMuted,
    required this.link,
    required this.primary,
    required this.onPrimary,
    required this.success,
    required this.warning,
    required this.danger,
    required this.dangerSurface,
    required this.reward,
    required this.special,
    required this.conduitIdle,
    required this.scrim,
  });

  final Color background;
  final Color surface;
  final Color surfaceRaised;
  final Color boardWell;
  final Color tile;
  final Color tileEdge;
  final Color border;
  final Color textPrimary;
  final Color textMuted;
  final Color link;
  final Color primary;
  final Color onPrimary;
  final Color success;
  final Color warning;
  final Color danger;
  final Color dangerSurface;
  final Color reward;
  final Color special;

  /// Tile-facing colour of an unpowered conduit (its outer band).
  final Color conduitIdle;
  final Color scrim;

  static const SnapColors light = SnapColors(
    background: Palette.lightBackground,
    surface: Palette.lightSurface,
    surfaceRaised: Palette.white,
    boardWell: Palette.lightSurfaceSunken,
    tile: Palette.lightTile,
    tileEdge: Palette.lightBorder,
    border: Palette.lightBorder,
    textPrimary: Palette.lightText,
    textMuted: Palette.lightTextMuted,
    link: Palette.blueOnLight,
    primary: Palette.electricBlue,
    onPrimary: Palette.white,
    success: Palette.green,
    warning: Palette.orange,
    danger: Palette.red,
    dangerSurface: Palette.red,
    reward: Palette.gold,
    special: Palette.violet,
    // Navy ink band; the white core is drawn inside it (BoardStyle, D-044).
    conduitIdle: Palette.lightText,
    scrim: Color(0x99080F1E),
  );

  static const SnapColors dark = SnapColors(
    background: Palette.darkBackground,
    surface: Palette.darkSurface,
    surfaceRaised: Palette.darkSurfaceRaised,
    boardWell: Palette.darkBoardWell,
    tile: Palette.darkTile,
    tileEdge: Palette.darkTileEdge,
    border: Palette.darkSurfaceRaised,
    textPrimary: Palette.darkText,
    textMuted: Palette.darkTextMuted,
    link: Palette.blueOnDark,
    primary: Palette.electricBlue,
    onPrimary: Palette.white,
    success: Palette.green,
    warning: Palette.orange,
    danger: Palette.red,
    dangerSurface: Palette.darkDangerSurface,
    reward: Palette.gold,
    special: Palette.violet,
    conduitIdle: Palette.darkText,
    scrim: Color(0xB3080F1E),
  );

  @override
  SnapColors copyWith({
    Color? background,
    Color? surface,
    Color? surfaceRaised,
    Color? boardWell,
    Color? tile,
    Color? tileEdge,
    Color? border,
    Color? textPrimary,
    Color? textMuted,
    Color? link,
    Color? primary,
    Color? onPrimary,
    Color? success,
    Color? warning,
    Color? danger,
    Color? dangerSurface,
    Color? reward,
    Color? special,
    Color? conduitIdle,
    Color? scrim,
  }) {
    return SnapColors(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceRaised: surfaceRaised ?? this.surfaceRaised,
      boardWell: boardWell ?? this.boardWell,
      tile: tile ?? this.tile,
      tileEdge: tileEdge ?? this.tileEdge,
      border: border ?? this.border,
      textPrimary: textPrimary ?? this.textPrimary,
      textMuted: textMuted ?? this.textMuted,
      link: link ?? this.link,
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      danger: danger ?? this.danger,
      dangerSurface: dangerSurface ?? this.dangerSurface,
      reward: reward ?? this.reward,
      special: special ?? this.special,
      conduitIdle: conduitIdle ?? this.conduitIdle,
      scrim: scrim ?? this.scrim,
    );
  }

  @override
  SnapColors lerp(ThemeExtension<SnapColors>? other, double t) {
    if (other is! SnapColors) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t) ?? b;
    return SnapColors(
      background: l(background, other.background),
      surface: l(surface, other.surface),
      surfaceRaised: l(surfaceRaised, other.surfaceRaised),
      boardWell: l(boardWell, other.boardWell),
      tile: l(tile, other.tile),
      tileEdge: l(tileEdge, other.tileEdge),
      border: l(border, other.border),
      textPrimary: l(textPrimary, other.textPrimary),
      textMuted: l(textMuted, other.textMuted),
      link: l(link, other.link),
      primary: l(primary, other.primary),
      onPrimary: l(onPrimary, other.onPrimary),
      success: l(success, other.success),
      warning: l(warning, other.warning),
      danger: l(danger, other.danger),
      dangerSurface: l(dangerSurface, other.dangerSurface),
      reward: l(reward, other.reward),
      special: l(special, other.special),
      conduitIdle: l(conduitIdle, other.conduitIdle),
      scrim: l(scrim, other.scrim),
    );
  }
}

extension SnapColorsContext on BuildContext {
  /// Semantic SNAP CIRCUIT colours for the current theme.
  SnapColors get snapColors =>
      Theme.of(this).extension<SnapColors>() ?? SnapColors.light;
}
