import 'dart:math' as math;

import 'package:flutter/painting.dart';
import 'package:snap_circuit/app/theme/art_tones.dart';

/// Ohmi's expression. In the cheer pose: how strongly Ohmi celebrates
/// (Phase 18.11: normal, hard, super hard win). In the other poses:
/// the Phase 18C acting faces ([focused], [sad], [thinking]).
enum MascotEmote {
  /// Happy arcs and a smile.
  happy,

  /// Happy arcs, a wide grin and two twinkles beside the visor.
  proud,

  /// Star eyes, a wide grin and twinkles.
  starstruck,

  /// Narrowed, determined eyes (operating machinery, Phase 18C).
  focused,

  /// Drooping eyes, sorrowful brows and a small frown (a lost level).
  sad,

  /// One eye squinting, gaze up and aside, a flat mouth (thinking).
  thinking,

  /// Wide eyes under raised brows and a small round mouth (Part 2: the
  /// moment a device switches on).
  surprised,

  /// Heavy lids and drifting "z"s: Home left alone for a while (18D).
  sleepy,

  /// A wink and a warm smile: cheering the player on after a miss (18D).
  encouraging,
}

/// The emote drawing on Ohmi's visor, shared by the eye painter.
abstract final class MascotEmotes {
  /// A five-point star eye centred on [c], [r] its outer radius.
  static void starEye(Canvas canvas, Offset c, double r, Paint glow) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final a = -math.pi / 2 + i * math.pi / 5;
      final k = i.isEven ? r : r * 0.46;
      final pt = c + Offset(math.cos(a) * k, math.sin(a) * k);
      i == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
    }
    path.close();
    canvas
      ..drawPath(
        path,
        Paint()
          ..color = ArtTones.starEye.withValues(alpha: 0.55)
          ..maskFilter = glow.maskFilter,
      )
      ..drawPath(path, Paint()..color = ArtTones.starEye)
      ..drawCircle(
        c + Offset(-r * 0.18, -r * 0.2),
        r * 0.14,
        Paint()..color = ArtTones.eyeCore,
      );
  }

  /// A four-point twinkle; [phase] 0…1 pulses its size.
  static void twinkle(Canvas canvas, Offset c, double r, double phase) {
    final k = r * (0.55 + 0.45 * math.sin(phase * 2 * math.pi).abs());
    final path = Path()
      ..moveTo(c.dx, c.dy - k)
      ..quadraticBezierTo(c.dx, c.dy, c.dx + k, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + k)
      ..quadraticBezierTo(c.dx, c.dy, c.dx - k, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - k)
      ..close();
    canvas.drawPath(path, Paint()..color = ArtTones.spark);
  }
}
