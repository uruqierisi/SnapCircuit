import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/painting.dart' show HSLColor;

import 'package:snap_circuit/app/theme/board_style.dart';
import 'package:snap_circuit/game/board/board_layout.dart';
import 'package:snap_circuit/game/board/channel_symbol.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';

/// Procedural tile art (TDD §9, DESIGN_SYSTEM §5). All methods draw into a
/// tile-local square `0..s`. Conduits are drawn in the tile's *base*
/// orientation; the caller rotates the canvas.
abstract final class TilePainter {
  /// Elbow radius of a corner conduit, per tile.
  static const double elbowFraction = 0.24;

  /// Inner stripe width, per conduit band.
  static const double stripeFraction = 0.52;

  /// Lightens (positive) or darkens (negative) [c] in HSL lightness.
  static Color shade(Color c, double amount) {
    final hsl = HSLColor.fromColor(c);
    return hsl
        .withLightness((hsl.lightness + amount).clamp(0.0, 1.0))
        .toColor();
  }

  /// The rounded tile body, its bevel lip and corner details.
  static void paintBody(
    Canvas canvas,
    double s, {
    required BoardStyle style,
    required Color decor,
    required bool locked,
    required bool empty,
  }) {
    final radius = Radius.circular(s * 0.10);
    if (empty) {
      _paintSlot(canvas, s, radius, style);
      return;
    }
    final lip = s * 0.045;
    final body = Rect.fromLTWH(0, 0, s, s - lip);
    final base = empty
        ? style.tileNeutral
        : locked
        ? style.tileLocked
        : style.isDark
        ? style.tileNeutral
        : decor;
    // Bevel lip below the body.
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(0, lip, s, s - lip), radius),
      Paint()..color = shade(base, style.isDark ? -0.05 : -0.16),
    );
    final top = style.isDark && !locked ? style.tileTop : shade(base, 0.05);
    canvas.drawRRect(
      RRect.fromRectAndRadius(body, radius),
      Paint()
        ..shader = Gradient.linear(body.topCenter, body.bottomCenter, [
          top,
          base,
        ]),
    );
    if (style.isDark) {
      // V5 dark tiles: a crisp decorative rim.
      final rim = math.max(1.4, s * 0.022);
      canvas.drawRRect(
        RRect.fromRectAndRadius(body.deflate(rim / 2), radius),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = rim
          ..color = (locked ? style.deviceMetalDeep : decor).withValues(
            alpha: 0.9,
          ),
      );
    }
    // Screw dot, top right.
    canvas.drawCircle(
      Offset(s * 0.86, s * 0.13),
      s * 0.02,
      Paint()
        ..color = style.isDark
            ? style.markerIdle.withValues(alpha: 0.45)
            : shade(base, -0.22).withValues(alpha: 0.55),
    );
  }

  /// An empty cell is a recessed slot in the board well, so playable tiles
  /// stand out (V5 vents).
  static void _paintSlot(
    Canvas canvas,
    double s,
    Radius radius,
    BoardStyle style,
  ) {
    final rect = Rect.fromLTWH(0, 0, s, s);
    final floor = shade(style.well, style.isDark ? 0.035 : 0.05);
    canvas
      ..drawRRect(RRect.fromRectAndRadius(rect, radius), Paint()..color = floor)
      ..drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(0, 0, s, s * 0.06), radius),
        Paint()..color = shade(style.well, -0.04).withValues(alpha: 0.6),
      );
    _paintVents(canvas, s, style);
  }

  static void _paintVents(Canvas canvas, double s, BoardStyle style) {
    final paint = Paint()
      ..color = shade(style.well, style.isDark ? 0.12 : 0.16)
      ..strokeWidth = math.max(1, s * 0.022)
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 4; i++) {
      final y = s * (0.34 + i * 0.1);
      canvas.drawLine(Offset(s * 0.28, y), Offset(s * 0.72, y), paint);
    }
  }

  /// Top-left marker. Unpowered: a neutral bar. Powered: the channel's
  /// colour bar and symbol, so identity never depends on colour alone.
  static void paintMarker(
    Canvas canvas,
    double s, {
    required BoardStyle style,
    required Color decor,
    required int? channel,
    required bool shorted,
    required double level,
  }) {
    final bar = RRect.fromRectAndRadius(
      Rect.fromLTWH(s * 0.09, s * 0.085, s * 0.18, s * 0.035),
      Radius.circular(s * 0.02),
    );
    final idle = style.isDark
        ? decor.withValues(alpha: 0.95)
        : style.markerIdle.withValues(alpha: 0.32);
    canvas.drawRRect(bar, Paint()..color = idle);
    final on = shorted
        ? style.danger
        : channel == null
        ? null
        : style.channel(channel);
    if (on == null || level <= 0) return;
    final ink = style.isDark ? on : style.conduitBand;
    canvas.drawRRect(
      bar,
      Paint()..color = (style.isDark ? on : ink).withValues(alpha: level),
    );
    final symbol = shorted
        ? ChannelSymbol.triangle
        : ChannelSymbol.forChannel(channel ?? 0);
    final path = symbol.path(Offset(s * 0.155, s * 0.2), s * 0.052);
    canvas
      ..drawPath(path, Paint()..color = ink.withValues(alpha: level))
      ..drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1, s * 0.012)
          ..color = (style.isDark ? style.well : style.conduitCore).withValues(
            alpha: level * 0.9,
          ),
      );
  }

  /// The conduit geometry of [type] in base orientation.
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

  /// Draws the conduit band and stripe, blending to the powered look by
  /// [level] (0 = idle, 1 = fully powered).
  static void paintConduit(
    Canvas canvas,
    double s,
    List<Path> paths, {
    required BoardStyle style,
    required int? channel,
    required bool shorted,
    required double level,
    required double glow,
  }) {
    if (paths.isEmpty) return;
    // Dark conduits are slimmer (V5): white on slate needs less mass.
    final w = s * BoardLayout.conduitFraction * (style.isDark ? 0.8 : 1);
    Paint stroke(double width, Color color) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.butt
      ..strokeJoin = StrokeJoin.round
      ..color = color;
    void all(Paint p) {
      for (final path in paths) {
        canvas.drawPath(path, p);
      }
    }

    final hot = shorted
        ? style.danger
        : channel == null
        ? null
        : style.channel(channel);
    final on = hot == null ? 0.0 : level;
    if (hot != null && on > 0 && !shorted) {
      if (style.isDark) {
        // Controlled glow: one soft blurred halo plus a tight inner one.
        all(
          stroke(w * 1.9, hot.withValues(alpha: 0.32 * on * (1 + glow)))
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * 0.45),
        );
        all(stroke(w * 1.35, hot.withValues(alpha: 0.28 * on * (1 + glow))));
      } else {
        // On saturated light tiles a coloured haze turns muddy; an
        // energised white outline reads cleanly on every body colour.
        all(
          stroke(
            w * (1.3 + 0.12 * glow),
            style.poweredCore.withValues(alpha: 0.95 * on),
          ),
        );
      }
    }
    if (style.isDark) {
      all(stroke(w + s * 0.04, style.well));
    }
    final band = hot == null
        ? style.conduitBand
        : Color.lerp(
                style.conduitBand,
                shorted
                    ? (style.isDark ? style.danger : style.conduitBand)
                    : style.poweredBand(channel ?? 0),
                on,
              ) ??
              style.conduitBand;
    all(stroke(w, band));
    final stripeIdle = style.conduitCore;
    final stripeOn = shorted
        ? (style.isDark ? style.poweredCore : style.danger)
        : style.poweredStripe(channel ?? 0);
    final stripeWidth = style.isDark
        ? w * (stripeFraction - 0.24 * on)
        : w * stripeFraction;
    if (!style.isDark || on > 0) {
      all(
        stroke(stripeWidth, Color.lerp(stripeIdle, stripeOn, on) ?? stripeIdle),
      );
    }
    if (!style.isDark && on > 0 && !shorted) {
      // White-hot centre line inside the channel stripe.
      all(stroke(w * 0.14, style.poweredCore.withValues(alpha: 0.85 * on)));
    }
  }

  /// Energy beads travelling along powered conduits. [phase] runs 0→1 once
  /// per tile length. Directions are in base orientation.
  static void paintPulses(
    Canvas canvas,
    double s, {
    required TileType type,
    required BoardStyle style,
    required Set<Direction> outward,
    required Set<Direction> inward,
    required double phase,
    required double level,
  }) {
    if (level <= 0 || (outward.isEmpty && inward.isEmpty)) return;
    final w = s * BoardLayout.conduitFraction * (style.isDark ? 0.8 : 1);
    final paint = Paint()..color = style.poweredCore.withValues(alpha: level);
    final radius = w * (style.isDark ? 0.2 : 0.17);
    void bead(Offset at, double t) {
      // Beads fade in and out at the tile edges for a seamless stream.
      final a = math.sin(math.pi * t.clamp(0.0, 1.0));
      canvas.drawCircle(
        at,
        radius * (0.7 + 0.3 * a),
        paint
          ..color = style.poweredCore.withValues(
            alpha: level * (0.35 + 0.65 * a),
          ),
      );
    }

    if (type == TileType.corner) {
      // One curved path N→E in base orientation.
      final metric = conduitPaths(type, s).single.computeMetrics().first;
      final reverse =
          outward.contains(Direction.north) || inward.contains(Direction.east);
      final t = reverse ? 1 - phase : phase;
      final at = metric.getTangentForOffset(metric.length * t)?.position;
      if (at != null) bead(at, phase);
      return;
    }
    final c = Offset(s / 2, s / 2);
    for (final d in inward) {
      if (phase >= 0.5) continue;
      final f = 1 - phase * 2;
      bead(c + Offset(d.colDelta * s / 2 * f, d.rowDelta * s / 2 * f), phase);
    }
    for (final d in outward) {
      if (phase < 0.5) continue;
      final f = (phase - 0.5) * 2;
      bead(c + Offset(d.colDelta * s / 2 * f, d.rowDelta * s / 2 * f), phase);
    }
  }
}
