import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/painting.dart' show HSLColor;

import 'package:snap_circuit/app/theme/board_style.dart';
import 'package:snap_circuit/game/board/board_layout.dart';
import 'package:snap_circuit/game/board/channel_symbol.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';

/// Procedural tile art (TDD §9, DESIGN_SYSTEM §5). All methods draw into a
/// tile-local square `0..s`. Conductors are drawn in the tile's *base*
/// orientation; the caller rotates the canvas.
///
/// A conductor is a slim track in [BoardStyle.conduitBand] (the tile-facing
/// edge, ≥ 3:1 on every surface, U-4) around a core. Powered, the core
/// carries the channel colour with a white-hot centre line.
abstract final class TilePainter {
  /// Elbow radius of a corner conductor, per tile.
  static const double elbowFraction = 0.22;

  /// Core width, per track width.
  static const double coreFraction = 0.5;

  /// Lightens (positive) or darkens (negative) [c] in HSL lightness.
  static Color shade(Color c, double amount) {
    final hsl = HSLColor.fromColor(c);
    return hsl
        .withLightness((hsl.lightness + amount).clamp(0.0, 1.0))
        .toColor();
  }

  /// Track width for a tile of side [s].
  static double trackWidth(double s) => s * BoardLayout.conduitFraction;

  static Paint _fill(Color c) => Paint()..color = c;

  static Paint _stroke(double w, Color c, {StrokeCap cap = StrokeCap.butt}) =>
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w
        ..strokeCap = cap
        ..strokeJoin = StrokeJoin.round
        ..color = c;

  /// The tile face: a flat plate with a hairline highlight and a soft
  /// contact shadow. Locked tiles get a reinforced steel face; empty cells a
  /// recessed slot.
  static void paintBody(
    Canvas canvas,
    double s, {
    required BoardStyle style,
    required Color decor,
    required bool locked,
    required bool empty,
  }) {
    final radius = Radius.circular(s * 0.10);
    final rect = Rect.fromLTWH(0, 0, s, s);
    if (empty) {
      _paintSlot(canvas, s, radius, style);
      return;
    }
    final face = locked ? style.tileLocked : style.surfaceFor(decor);
    final top = locked
        ? shade(style.tileLocked, style.isDark ? 0.03 : 0.05)
        : style.surfaceTopFor(decor);
    // Contact shadow on the well.
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(rect.shift(Offset(0, s * 0.03)), radius),
        _fill(style.well.withValues(alpha: style.isDark ? 0.9 : 0.45)),
      )
      ..drawRRect(
        RRect.fromRectAndRadius(rect, radius),
        Paint()
          ..shader = Gradient.linear(rect.topCenter, rect.bottomCenter, [
            top,
            face,
          ]),
      );
    // Bottom inner shade: depth without a plastic lip.
    canvas
      ..save()
      ..clipRRect(RRect.fromRectAndRadius(rect, radius))
      ..drawRect(
        Rect.fromLTWH(0, s * 0.9, s, s * 0.1),
        Paint()
          ..shader = Gradient.linear(Offset(0, s * 0.9), Offset(0, s), [
            style.well.withValues(alpha: 0),
            style.well.withValues(alpha: style.isDark ? 0.35 : 0.16),
          ]),
      )
      ..restore();
    // Hairline edge highlight along the top.
    final hairline = math.max(1.0, s * 0.012);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect.deflate(hairline / 2), radius),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = hairline
        ..shader = Gradient.linear(rect.topCenter, rect.center, [
          style.conduitCore.withValues(alpha: style.isDark ? 0.16 : 0.42),
          style.conduitCore.withValues(alpha: 0),
        ]),
    );
    if (style.isDark && !locked) {
      // A restrained decorative rim (V5), not a thick outline.
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect.deflate(hairline), radius),
        _stroke(hairline, decor.withValues(alpha: 0.42)),
      );
    }
    if (locked) _paintReinforcement(canvas, s, style);
  }

  /// Steel corner brackets: a reinforced, fixed tile.
  static void _paintReinforcement(Canvas canvas, double s, BoardStyle style) {
    final arm = s * 0.16;
    final inset = s * 0.07;
    final w = math.max(1.5, s * 0.03);
    final paint = _stroke(
      w,
      style.isDark ? style.deviceMetal.withValues(alpha: 0.7) : style.lockPlate,
      cap: StrokeCap.round,
    );
    for (final (x, y, dx, dy) in [
      (inset, inset, 1.0, 1.0),
      (s - inset, inset, -1.0, 1.0),
      (inset, s - inset, 1.0, -1.0),
      (s - inset, s - inset, -1.0, -1.0),
    ]) {
      canvas.drawPath(
        Path()
          ..moveTo(x, y + dy * arm)
          ..lineTo(x, y)
          ..lineTo(x + dx * arm, y),
        paint,
      );
    }
  }

  /// An empty cell: a quiet recessed slot that never reads as a tile.
  static void _paintSlot(
    Canvas canvas,
    double s,
    Radius radius,
    BoardStyle style,
  ) {
    final rect = Rect.fromLTWH(0, 0, s, s).deflate(s * 0.04);
    // Light: a pale recess just below the frame; dark: barely off the well.
    final floor = style.isDark
        ? shade(style.well, 0.025)
        : Color.lerp(style.frame, style.well, 0.28) ?? style.well;
    canvas
      ..drawRRect(RRect.fromRectAndRadius(rect, radius), _fill(floor))
      ..save()
      ..clipRRect(RRect.fromRectAndRadius(rect, radius))
      ..drawRect(
        Rect.fromLTWH(rect.left, rect.top, rect.width, s * 0.14),
        Paint()
          ..shader = Gradient.linear(
            rect.topCenter,
            Offset(rect.center.dx, rect.top + s * 0.14),
            [
              style.well.withValues(alpha: style.isDark ? 0.7 : 0.35),
              style.well.withValues(alpha: 0),
            ],
          ),
      )
      ..restore();
    final dot = _fill(
      style.isDark
          ? shade(style.well, 0.09)
          : style.well.withValues(alpha: 0.35),
    );
    for (final (x, y) in [(0.2, 0.2), (0.8, 0.2), (0.2, 0.8), (0.8, 0.8)]) {
      canvas.drawCircle(Offset(s * x, s * y), s * 0.018, dot);
    }
  }

  /// Corner identity. Dark idle: the V5 decorative tick. Powered: the
  /// channel's symbol, so identity never depends on colour alone.
  static void paintMarker(
    Canvas canvas,
    double s, {
    required BoardStyle style,
    required Color decor,
    required int? channel,
    required bool shorted,
    required double level,
  }) {
    if (style.isDark) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(s * 0.1, s * 0.09, s * 0.14, s * 0.03),
          Radius.circular(s * 0.015),
        ),
        _fill(decor.withValues(alpha: 0.9 * (1 - level))),
      );
    }
    final on = shorted
        ? style.danger
        : channel == null
        ? null
        : style.channel(channel);
    if (on == null || level <= 0) return;
    final symbol = shorted
        ? ChannelSymbol.triangle
        : ChannelSymbol.forChannel(channel ?? 0);
    final path = symbol.path(Offset(s * 0.16, s * 0.16), s * 0.06);
    canvas
      ..drawPath(path, _fill(on.withValues(alpha: level)))
      ..drawPath(
        path,
        _stroke(
          math.max(1, s * 0.014),
          (style.isDark ? style.poweredCore : style.conduitBand).withValues(
            alpha: level,
          ),
        ),
      );
  }

  /// The conductor geometry of [type] in base orientation.
  static List<Path> conduitPaths(TileType type, double s) {
    final c = s / 2;
    Path arm(Direction d) => Path()
      ..moveTo(c, c)
      ..lineTo(c + d.colDelta * c, c + d.rowDelta * c);
    switch (type) {
      case TileType.straight:
        return [
          Path()
            ..moveTo(c, 0)
            ..lineTo(c, s),
        ];
      case TileType.corner:
        final r = s * elbowFraction;
        return [
          Path()
            ..moveTo(c, 0)
            ..lineTo(c, c - r)
            ..arcToPoint(
              Offset(c + r, c),
              radius: Radius.circular(r),
              clockwise: false,
            )
            ..lineTo(s, c),
        ];
      case TileType.tee:
        return [
          Path()
            ..moveTo(c, 0)
            ..lineTo(c, s),
          arm(Direction.east),
        ];
      case TileType.cross:
        return [
          Path()
            ..moveTo(c, 0)
            ..lineTo(c, s),
          Path()
            ..moveTo(0, c)
            ..lineTo(s, c),
        ];
      case TileType.empty:
        return const [];
    }
  }

  /// Draws the conductor, blending to the powered look by [level]
  /// (0 = idle, 1 = fully powered). [glow] (0..1) is the win flourish.
  static void paintConduit(
    Canvas canvas,
    double s,
    List<Path> paths, {
    required TileType type,
    required BoardStyle style,
    required int? channel,
    required bool shorted,
    required double level,
    required double glow,
  }) {
    if (paths.isEmpty) return;
    final w = trackWidth(s);
    void all(Paint p) {
      for (final path in paths) {
        canvas.drawPath(path, p);
      }
    }

    final hot = shorted
        ? style.danger
        : channel == null
        ? null
        : style.poweredBand(channel);
    final on = hot == null ? 0.0 : level;
    // Recessed groove under the track (dark) / luminous halo (powered).
    if (style.isDark) all(_stroke(w * 1.55, style.well.withValues(alpha: 0.8)));
    if (hot != null && on > 0 && !shorted) {
      final halo = style.isDark ? hot : style.poweredCore;
      all(
        _stroke(
          w * (2.3 + glow * 0.6),
          halo.withValues(alpha: (style.isDark ? 0.22 : 0.5) * on),
        ),
      );
      all(
        _stroke(
          w * (1.55 + glow * 0.3),
          halo.withValues(alpha: (style.isDark ? 0.3 : 0.75) * on),
        ),
      );
    }
    // Track: the tile-facing edge (U-4).
    final idleTrack = style.conduitBand;
    final track = style.isDark && hot != null
        ? Color.lerp(idleTrack, hot, on) ?? idleTrack
        : idleTrack;
    all(_stroke(w, track));
    // Core.
    // Light plate: a white wire inside the ink track. Trace and dark: the
    // track alone until powered.
    final idleCore = style.isDark ? style.conduitBand : style.conduitCore;
    final hotCore = shorted
        ? style.danger
        : style.isDark
        ? style.poweredCore
        : (channel == null ? idleCore : style.channel(channel));
    final core = Color.lerp(idleCore, hotCore, on) ?? idleCore;
    final coreW = style.isDark ? w * coreFraction * on : w * coreFraction;
    if (coreW > 0.2) all(_stroke(coreW, core));
    if (on > 0 && !style.isDark && !shorted) {
      all(_stroke(w * 0.16, style.poweredCore.withValues(alpha: 0.9 * on)));
    }
    _paintNode(canvas, s, type, style, track, core, on);
  }

  /// A node where three or four arms meet.
  static void _paintNode(
    Canvas canvas,
    double s,
    TileType type,
    BoardStyle style,
    Color track,
    Color core,
    double on,
  ) {
    if (type != TileType.tee && type != TileType.cross) return;
    final w = trackWidth(s);
    final c = Offset(s / 2, s / 2);
    final idle = style.isDark ? style.conduitBand : style.conduitCore;
    canvas
      ..drawCircle(c, w * 0.85, _fill(track))
      ..drawCircle(c, w * 0.42, _fill(Color.lerp(idle, core, on) ?? core));
  }
}
