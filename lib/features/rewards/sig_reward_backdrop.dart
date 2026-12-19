import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';

/// The reward scene behind every reveal (Phase 18B): deep midnight navy
/// in both themes (rewards read best on the dark foundation), a soft
/// light at [focus], and slow rays turning with [time]. [strength] 0…1
/// fades it in and out; [gold] warms it for milestones.
class SigRewardBackdrop extends StatelessWidget {
  const SigRewardBackdrop({
    required this.strength,
    required this.time,
    this.focus = const Alignment(0, -0.1),
    this.gold = false,
    this.rays = true,
    super.key,
  });

  final double strength;
  final double time;
  final Alignment focus;
  final bool gold;
  final bool rays;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      painter: _Backdrop(
        SignaturePalette.darkMode,
        strength,
        time,
        focus,
        gold,
        rays,
      ),
      child: const SizedBox.expand(),
    ),
  );
}

class _Backdrop extends CustomPainter {
  _Backdrop(this.p, this.k, this.time, this.focus, this.gold, this.rays);

  final SignaturePalette p;
  final double k;
  final double time;
  final Alignment focus;
  final bool gold;
  final bool rays;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    // Fully opaque once in: anything behind (the crate sheet, the store
    // list) ghosted through at 94 % on the emulator.
    canvas.drawRect(
      rect,
      Paint()..color = p.backgroundTop.withValues(alpha: k.clamp(0.0, 1.0)),
    );
    final c = focus.alongSize(size);
    final r = size.longestSide * 0.62;
    final light = gold ? p.gold : p.energyOf(0);
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(
          colors: [
            light.withValues(alpha: 0.32 * k),
            light.withValues(alpha: 0.08 * k),
            light.withValues(alpha: 0),
          ],
          stops: const [0, 0.35, 1],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
    if (!rays) return;
    const count = 14;
    final turn = time * 0.08;
    final paint = Paint()..color = light.withValues(alpha: 0.07 * k);
    for (var i = 0; i < count; i++) {
      final a = turn + i * 2 * math.pi / count;
      canvas.drawPath(
        Path()
          ..moveTo(c.dx, c.dy)
          ..lineTo(c.dx + r * math.cos(a - 0.08), c.dy + r * math.sin(a - 0.08))
          ..lineTo(c.dx + r * math.cos(a + 0.08), c.dy + r * math.sin(a + 0.08))
          ..close(),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_Backdrop old) =>
      old.k != k || old.time != time || old.gold != gold || old.rays != rays;
}
