import 'dart:math' as math;
import 'dart:ui';

import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/game/board/sig_layout.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';

/// Tactile board feedback (Phase 17.3): cheap vector strokes, no blur.
/// A turning tile lifts off its socket and casts a shadow, lands with a
/// snap flash, powered conductors crackle now and then, and the tray rim
/// charges as receivers come on.
abstract final class SigFeel {
  /// Seconds a landing flash lasts.
  static const double landing = 0.16;

  /// Mean seconds between crackles on one powered tile.
  static const double crackleEvery = 2.3;

  /// Seconds one crackle lasts.
  static const double crackleLife = 0.11;

  /// How far a turning tile lifts at mid-turn (fraction of the tile).
  static const double lift = 0.05;

  /// The shadow of a tile lifted by a turn at progress [k] (0…1).
  static void shadow(Canvas c, Rect r, double radius, double k, Color shade) {
    final h = math.sin(math.pi * k.clamp(0, 1));
    if (h <= 0) return;
    c.drawRRect(
      RRect.fromRectAndRadius(
        r.shift(Offset(0, r.height * lift * h)).deflate(r.width * 0.02),
        Radius.circular(radius),
      ),
      Paint()..color = shade.withValues(alpha: 0.35 * h),
    );
  }

  /// Vertical lift (pixels, upward negative) at progress [k].
  static double liftAt(Rect r, double k) =>
      -r.height * lift * 0.5 * math.sin(math.pi * k.clamp(0, 1));

  /// The snap of a landed quarter turn: a bright rim that widens and
  /// fades over [landing] seconds; [k] is its progress 0…1.
  static void snap(Canvas c, Rect r, double radius, double k, Color core) {
    if (k < 0 || k >= 1) return;
    final fade = 1 - k;
    c.drawRRect(
      RRect.fromRectAndRadius(
        r.inflate(r.width * 0.06 * k),
        Radius.circular(radius * (1 + 0.3 * k)),
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.5, r.width * 0.05 * fade)
        ..color = core.withValues(alpha: 0.75 * fade * fade),
    );
  }

  /// A short electric crackle on powered tile [pos] at [now]: a jagged
  /// arc near the conductor, deterministic per tile and time window.
  static void crackle(
    Canvas c,
    Rect r,
    GridPosition pos,
    double now,
    Color energy,
    Color core,
  ) {
    final k = crackleAt(pos, now);
    if (k == null) return;
    final seed = _seed(pos);
    final window = (now / crackleEvery).floor();
    final a = _hash(seed ^ window) * 2 * math.pi;
    final centre = r.center;
    final len = r.width * 0.34;
    final dir = Offset(math.cos(a), math.sin(a));
    final normal = Offset(-dir.dy, dir.dx);
    final path = Path()..moveTo(centre.dx, centre.dy);
    for (var i = 1; i <= 4; i++) {
      final jag = (i.isEven ? 1 : -1) * r.width * 0.06;
      final at = centre + dir * (len * i / 4) + normal * jag;
      path.lineTo(at.dx, at.dy);
    }
    final fade = 1 - k;
    c
      ..drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = r.width * 0.05
          ..strokeJoin = StrokeJoin.round
          ..color = energy.withValues(alpha: 0.5 * fade),
      )
      ..drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = r.width * 0.018
          ..strokeJoin = StrokeJoin.round
          ..color = core.withValues(alpha: 0.95 * fade),
      );
  }

  /// Progress 0…1 of the crackle on [pos] at [now], or null when none:
  /// one per [crackleEvery] window, at a per-tile pseudo-random moment.
  static double? crackleAt(GridPosition pos, double now) {
    final window = (now / crackleEvery).floor();
    final offset =
        _hash(_seed(pos) + window * 7919) * (crackleEvery - crackleLife);
    final k = (now - window * crackleEvery - offset) / crackleLife;
    return k < 0 || k > 1 ? null : k;
  }

  static int _seed(GridPosition pos) => pos.row * 92821 + pos.col * 68917;

  /// The tray rim charging with power: [charge] is the lit share of the
  /// receivers (0…1), breathing gently once the board is full.
  static void charge(
    Canvas c,
    SigLayout l,
    SignaturePalette p,
    double charge,
    double now,
    Color energy,
  ) {
    if (charge <= 0) return;
    final breathe = charge >= 1 ? 0.75 + 0.25 * math.sin(now * 3.2) : 1.0;
    final rr = RRect.fromRectAndRadius(l.frame, Radius.circular(l.frameRadius));
    c
      ..drawRRect(
        rr.inflate(l.tile * 0.025),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = l.tile * 0.07
          ..color = energy.withValues(alpha: 0.22 * charge * breathe),
      )
      ..drawRRect(
        rr.deflate(0.5),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.2, l.tile * 0.018)
          ..color = Color.lerp(
            p.trayRim,
            energy,
            charge,
          )!.withValues(alpha: 0.6 + 0.4 * charge * breathe),
      );
  }

  /// Deterministic 0…1 hash (no platform RNG in the render path).
  static double _hash(int n) {
    var x = (n * 0x9E3779B1) & 0x7FFFFFFF;
    x = ((x ^ (x >> 15)) * 0x2C1B3C6D) & 0x7FFFFFFF;
    x ^= x >> 13;
    return (x & 0xFFFF) / 0xFFFF;
  }
}
