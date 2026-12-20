import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:snap_circuit/app/theme/victory_tones.dart';
import 'package:snap_circuit/game/levels/level_prestige.dart';

/// Star impacts of the victory panel (Phase 18D Part 2): each earned star
/// lands with a shock ring and a spray of sparks in the prestige colour
/// (more sparks for harder levels). Super Hard adds its signature
/// overcharge once the last earned star has landed: lightning links the
/// stars and one energy ring sweeps out across the panel. Plain strokes
/// only (no blur, no layers), so the GPU-bound victory stays cheap.
class SigVictoryImpact extends CustomPainter {
  SigVictoryImpact({
    required this.tone,
    required this.prestige,
    required this.impacts,
    required this.surge,
    required this.time,
  });

  final VictoryTone tone;
  final LevelPrestige prestige;

  /// Impact progress 0…1 of each of the three stars (0 before it lands
  /// and after its impact is over).
  final List<double> impacts;

  /// Super Hard overcharge progress 0…1 (0 when not playing).
  final double surge;

  /// Seconds, for the lightning flicker.
  final double time;

  /// Star centres in the stars row (its width spans the panel): the
  /// middle star sits higher and larger (see [SigVictoryStars]).
  static List<Offset> centres(Size size) {
    final mid = size.width / 2;
    return [Offset(mid - 76, 66), Offset(mid, 40), Offset(mid + 76, 66)];
  }

  /// Star radius per slot (64 dp outer stars, 80 dp middle star).
  static double radius(int i) => i == 1 ? 34 : 27;

  /// Sparks per impact: 8 for Normal, 10 for Hard, 12 for Super Hard.
  int get sparks => 8 + 2 * prestige.index;

  static bool _live(double k) => k > 0 && k < 1;

  @override
  void paint(Canvas canvas, Size size) {
    final at = centres(size);
    for (var i = 0; i < 3 && i < impacts.length; i++) {
      final k = impacts[i];
      if (_live(k)) _impact(canvas, at[i], radius(i), k, i);
    }
    if (_live(surge)) _overcharge(canvas, size, at, surge);
  }

  void _impact(Canvas canvas, Offset c, double r, double k, int slot) {
    final ease = 1 - math.pow(1 - k, 3).toDouble();
    final fade = 1 - k;
    canvas.drawCircle(
      c,
      r * (0.9 + 1.4 * ease),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1 + 3 * fade
        ..color = tone.bright.withValues(alpha: 0.9 * fade),
    );
    final spark = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.2 + 1.6 * fade;
    final n = sparks;
    for (var j = 0; j < n; j++) {
      final a = 2 * math.pi * j / n + slot * 0.37;
      final dir = Offset(math.cos(a), math.sin(a));
      final inner = r * (0.8 + 1.5 * ease);
      final outer = inner + r * (0.25 + 0.3 * (j.isEven ? 1 : 0.5)) * fade;
      spark.color = (j.isEven ? tone.second : tone.bright).withValues(
        alpha: fade,
      );
      canvas.drawLine(c + dir * inner, c + dir * outer, spark);
    }
  }

  void _overcharge(Canvas canvas, Size size, List<Offset> at, double s) {
    final glow = math.sin(math.pi * s);
    final bolt = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final (a, b) in [(at[0], at[1]), (at[1], at[2])]) {
      final path = _bolt(a, b, (time * 14).floor());
      bolt
        ..strokeWidth = 5 * glow
        ..color = tone.second.withValues(alpha: 0.35 * glow);
      canvas.drawPath(path, bolt);
      bolt
        ..strokeWidth = 1.8 * glow
        ..color = tone.bright.withValues(alpha: glow);
      canvas.drawPath(path, bolt);
    }
    final ease = 1 - math.pow(1 - s, 2).toDouble();
    canvas.drawCircle(
      at[1],
      40 + ease * size.width * 0.55,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2 + 4 * (1 - s)
        ..color = tone.bright.withValues(alpha: 0.7 * (1 - s)),
    );
  }

  /// A jagged bolt from [a] to [b]; [seed] changes the jags a few times a
  /// second (deterministic, no RNG in the paint path).
  static Path _bolt(Offset a, Offset b, int seed) {
    const segments = 6;
    final d = b - a;
    final normal = Offset(-d.dy, d.dx) / d.distance;
    final path = Path()..moveTo(a.dx, a.dy);
    for (var i = 1; i < segments; i++) {
      final h = ((i * 7919 + seed * 104729) % 97) / 97 - 0.5;
      final p = a + d * (i / segments) + normal * (h * 14);
      path.lineTo(p.dx, p.dy);
    }
    path.lineTo(b.dx, b.dy);
    return path;
  }

  @override
  bool shouldRepaint(SigVictoryImpact old) =>
      old.surge != surge ||
      old.time != time ||
      old.tone != tone ||
      old.prestige != prestige ||
      !_sameImpacts(old.impacts, impacts);

  static bool _sameImpacts(List<double> a, List<double> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
