import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/shared/signature/sig_mascot.dart';
import 'package:snap_circuit/shared/signature/sig_mascot_emote.dart';

/// Out of Moves recovered (Phase 18C Part 2): Ohmi pops up from the foot
/// of the screen's corner, cheering, and sends a bolt of energy up the
/// left gutter into the moves counter ([to]). It never crosses the board
/// and ignores taps, so play continues at once. [k] is 0…1 (`SigMotion.movesGain`).
class SigMovesTransfer extends StatelessWidget {
  const SigMovesTransfer({
    required this.palette,
    required this.k,
    required this.to,
    this.still = false,
    super.key,
  });

  final SignaturePalette palette;
  final double k;
  final Offset to;
  final bool still;

  /// The bolt leaves at 0.12 and lands at [arrive]; the counter charges
  /// from there.
  static const double arrive = 0.55;

  /// The counter's charge (0…1…0) at transfer progress [k].
  static double charge(double k) => k < arrive
      ? 0
      : math.sin(math.pi * ((k - arrive) / (1 - arrive)).clamp(0.0, 1.0));

  @override
  Widget build(BuildContext context) {
    if (k <= 0 || k >= 1) return const SizedBox.shrink();
    const ohmi = 76.0;
    // Rises in, holds, sinks away.
    final show = still
        ? 1.0
        : Curves.easeOut.transform((k / 0.2).clamp(0.0, 1.0)) *
              (1 - Curves.easeIn.transform(((k - 0.75) / 0.25).clamp(0, 1)));
    return IgnorePointer(
      child: LayoutBuilder(
        builder: (context, box) {
          final from = Offset(ohmi * 0.32, box.maxHeight - ohmi * 0.75);
          return Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(painter: _BoltPainter(palette, k, from, to)),
              ),
              Positioned(
                left: -ohmi * 0.22,
                top: box.maxHeight - ohmi * show,
                child: Opacity(
                  opacity: show.clamp(0.0, 1.0),
                  child: SigMascot(
                    height: ohmi,
                    pose: MascotPose.cheer,
                    emote: MascotEmote.happy,
                    still: still,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _BoltPainter extends CustomPainter {
  _BoltPainter(this.p, this.k, this.from, this.to);

  final SignaturePalette p;
  final double k;
  final Offset from;
  final Offset to;

  /// The gutter beside the board the bolt climbs.
  static const double gutter = 7;

  /// Up the gutter, then a short curve into the counter's ring.
  Offset _at(double u) {
    final turn = Offset(gutter, to.dy + 44);
    final end = Offset(to.dx - 30, to.dy);
    final rise = (from.dy - turn.dy).abs() + (from.dx - gutter).abs();
    const bend = 70.0;
    final split = rise / (rise + bend);
    if (u <= split) {
      final v = u / split;
      final corner = Offset(gutter, from.dy);
      final across = (from.dx - gutter).abs() / rise;
      return v < across
          ? Offset.lerp(from, corner, v / across) ?? from
          : Offset.lerp(corner, turn, (v - across) / (1 - across)) ?? turn;
    }
    final v = (u - split) / (1 - split);
    final c = Offset(gutter, to.dy);
    final a = Offset.lerp(turn, c, v) ?? turn;
    final b = Offset.lerp(c, end, v) ?? end;
    return Offset.lerp(a, b, v) ?? end;
  }

  @override
  void paint(Canvas canvas, Size size) {
    const start = 0.12;
    final u = ((k - start) / (SigMovesTransfer.arrive - start)).clamp(0.0, 1.0);
    if (u <= 0 || u >= 1) return;
    final colour = p.energyOf(0);
    final head = Curves.easeInOut.transform(u);
    final tail = math.max(0.0, head - 0.3);
    final trail = Path()..moveTo(_at(tail).dx, _at(tail).dy);
    for (var i = 1; i <= 24; i++) {
      final q = _at(tail + (head - tail) * i / 24);
      trail.lineTo(q.dx, q.dy);
    }
    canvas
      ..drawPath(
        trail,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 10
          ..color = colour.withValues(alpha: 0.22)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      )
      ..drawPath(
        trail,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 3.5
          ..color = colour,
      );
    final tip = _at(head);
    canvas
      ..drawCircle(
        tip,
        14,
        Paint()
          ..color = colour.withValues(alpha: 0.35)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
      )
      ..drawCircle(tip, 5, Paint()..color = p.onAccent);
  }

  @override
  bool shouldRepaint(_BoltPainter old) =>
      old.k != k || old.to != to || old.from != from || old.p != p;
}
