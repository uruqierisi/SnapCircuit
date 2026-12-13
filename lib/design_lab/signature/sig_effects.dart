import 'dart:math' as math;
import 'dart:ui';

import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/design_lab/signature/sig_layout.dart';
import 'package:snap_circuit/game/board/channel_symbol.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';

/// Concept D board effects that are cheap vector strokes: the tray, links,
/// sparks, focus rings and channel chips. No live blur anywhere.
abstract final class SigEffects {
  /// The tray: a deep navy plate with a fine rim light and recessed
  /// sockets. The same in both themes, so the board always sits on depth.
  static Picture tray(SignaturePalette p, SigLayout l) {
    final rec = PictureRecorder();
    final c = Canvas(rec);
    final rr = RRect.fromRectAndRadius(l.frame, Radius.circular(l.frameRadius));
    c
      ..drawRRect(
        rr.shift(Offset(0, l.tile * 0.06)),
        Paint()
          ..color = p.shadow
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, l.tile * 0.12),
      )
      ..drawRRect(rr, Paint()..color = p.tray)
      ..drawRRect(
        rr.deflate(0.5),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1, l.tile * 0.016)
          ..shader = Gradient.linear(l.frame.topCenter, l.frame.bottomCenter, [
            p.trayRim,
            p.trayRim.withValues(alpha: 0.15),
          ]),
      );
    final slot = Paint()..color = p.slot;
    for (var r = 0; r < l.rows; r++) {
      for (var col = 0; col < l.cols; col++) {
        c.drawRRect(
          RRect.fromRectAndRadius(
            l.tileRect(GridPosition(r, col)).inflate(l.gap * 0.22),
            Radius.circular(l.radius * 1.15),
          ),
          slot,
        );
      }
    }
    return rec.endRecording();
  }

  /// An empty socket: an engraved outline, clearly not a playable tile.
  static void empty(Canvas c, SignaturePalette p, Rect r) {
    c.drawRRect(
      RRect.fromRectAndRadius(
        r.inflate(r.width * 0.04),
        Radius.circular(r.width * 0.12),
      ),
      Paint()..color = p.tray,
    );
    c.drawRRect(
      RRect.fromRectAndRadius(
        r.deflate(r.width * 0.06),
        Radius.circular(r.width * 0.08),
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1, r.width * 0.018)
        ..color = p.trayRim.withValues(alpha: 0.5),
    );
  }

  /// The trace between the frame and a device: the same conductor as the
  /// tiles, lit when the device is powered.
  static void link(
    Canvas c,
    SignaturePalette p,
    Offset from,
    Offset to,
    double tile,
    Color? energy,
    double lit,
  ) {
    Paint stroke(double w, Color col) => Paint()
      ..strokeWidth = w
      ..strokeCap = StrokeCap.butt
      ..color = col;
    c
      ..drawLine(from, to, stroke(tile * SigGeometry.groove, p.slot))
      ..drawLine(from, to, stroke(tile * SigGeometry.trace, p.lockedInlay));
    if (energy != null && lit > 0) {
      c
        ..drawLine(
          from,
          to,
          stroke(tile * SigGeometry.litCasing, p.casing.withValues(alpha: lit)),
        )
        ..drawLine(
          from,
          to,
          stroke(tile * SigGeometry.litBand, energy.withValues(alpha: lit)),
        )
        ..drawLine(
          from,
          to,
          stroke(tile * SigGeometry.litCore, p.core.withValues(alpha: lit)),
        );
    }
  }

  /// A spark: a short burst of rays and a flash, [k] 0…1 of its life.
  static void spark(
    Canvas c,
    Offset at,
    double size,
    Color energy,
    Color core,
    double k,
    int seed,
  ) {
    if (k < 0 || k > 1) return;
    final fade = 1 - k;
    c.drawCircle(
      at,
      size * (0.25 + 0.35 * k),
      Paint()
        ..shader = Gradient.radial(
          at,
          size * (0.25 + 0.35 * k),
          [
            core.withValues(alpha: 0.9 * fade),
            energy.withValues(alpha: 0.45 * fade),
            energy.withValues(alpha: 0),
          ],
          [0, 0.4, 1],
        ),
    );
    final ray = Paint()
      ..strokeWidth = math.max(1, size * 0.045)
      ..strokeCap = StrokeCap.round
      ..color = core.withValues(alpha: fade);
    for (var i = 0; i < 6; i++) {
      final a = seed * 0.9 + i * math.pi / 3 + (i.isEven ? 0.2 : -0.15);
      final d = Offset(math.cos(a), math.sin(a));
      final r0 = size * (0.18 + 0.4 * k);
      final r1 = r0 + size * 0.16 * fade;
      c.drawLine(at + d * r0, at + d * r1, ray);
    }
  }

  /// Focus ring: hint (gold, breathing) or selection (white, steady).
  static void ring(
    Canvas c,
    Rect r,
    double radius,
    Color colour,
    double breathe, {
    double width = 0.045,
  }) {
    c.drawRRect(
      RRect.fromRectAndRadius(
        r.inflate(r.width * (0.045 + 0.025 * breathe)),
        Radius.circular(radius * 1.35),
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(2.5, r.width * width)
        ..color = colour,
    );
  }

  /// Tutorial tap cue: a finger dot with an expanding ripple.
  static void tapCue(Canvas c, Rect r, SignaturePalette p, double time) {
    final ripple = (time * 0.9) % 1;
    final at = r.center + Offset(r.width * 0.22, r.width * 0.22);
    c
      ..drawCircle(
        at,
        r.width * (0.08 + 0.17 * ripple),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.5, r.width * 0.025)
          ..color = p.hint.withValues(alpha: 1 - ripple),
      )
      ..drawCircle(at, r.width * 0.08, Paint()..color = p.hint)
      ..drawCircle(at, r.width * 0.035, Paint()..color = p.groove);
  }

  /// Channel identity chip (shape, not colour) on a powered tile.
  static void chip(
    Canvas c,
    Rect r,
    SignaturePalette p,
    int channel,
    double lit,
  ) {
    if (lit <= 0) return;
    final at = r.topRight + Offset(-r.width * 0.17, r.width * 0.17);
    final energy = p.energyOf(channel);
    c
      ..drawCircle(
        at,
        r.width * 0.13,
        Paint()..color = p.tray.withValues(alpha: lit),
      )
      ..drawCircle(
        at,
        r.width * 0.13,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = r.width * 0.025
          ..color = energy.withValues(alpha: lit),
      )
      ..drawPath(
        ChannelSymbol.forChannel(channel).path(at, r.width * 0.07),
        Paint()..color = energy.withValues(alpha: lit),
      );
  }

  /// Short-circuit marker: a red X over the junction, flickering.
  static void short(Canvas c, Rect r, SignaturePalette p, double time) {
    final k = 0.6 + 0.4 * math.sin(time * 22).abs();
    final paint = Paint()
      ..strokeWidth = r.width * 0.07
      ..strokeCap = StrokeCap.round
      ..color = p.danger.withValues(alpha: k);
    final d = r.width * 0.14;
    c
      ..drawCircle(
        r.center,
        r.width * 0.22,
        Paint()..color = p.tray.withValues(alpha: 0.85),
      )
      ..drawLine(r.center.translate(-d, -d), r.center.translate(d, d), paint)
      ..drawLine(r.center.translate(d, -d), r.center.translate(-d, d), paint);
  }
}
