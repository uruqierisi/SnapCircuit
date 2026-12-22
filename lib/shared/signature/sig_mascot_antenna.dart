import 'dart:ui';

import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/app/theme/art_tones.dart';
import 'package:snap_circuit/shared/signature/sig_mascot_emote.dart';

/// Ohmi's antenna reacting to the mood (Phase 18E): a soft glow around
/// the approved bulb (the art itself is never changed). Excited moods
/// brighten and pulse it, quiet ones barely light it, sad or sleepy Ohmi
/// lets it go dim. It follows the hover clock, so no extra ticker runs.
abstract final class MascotAntenna {
  /// The bulb centre of each pose, as fractions of the 640 px pose image
  /// (measured on the artwork).
  static const Map<MascotPose, Offset> tip = {
    MascotPose.idle: Offset(0.370, 0.038),
    MascotPose.cheer: Offset(0.370, 0.041),
    MascotPose.worried: Offset(0.440, 0.040),
    MascotPose.point: Offset(0.259, 0.041),
  };

  /// Glow strength 0…1 for [emote] at hover phase [hover] (−1…1).
  static double glowOf(MascotEmote emote, double hover) {
    final pulse = 0.5 + 0.5 * hover;
    return switch (emote) {
      MascotEmote.starstruck || MascotEmote.proud => 0.55 + 0.45 * pulse,
      MascotEmote.surprised => 0.9,
      MascotEmote.focused || MascotEmote.happy => 0.3 + 0.25 * pulse,
      MascotEmote.encouraging || MascotEmote.relieved => 0.25 + 0.2 * pulse,
      MascotEmote.sad || MascotEmote.sleepy => 0.0,
      _ => 0.12 + 0.08 * pulse,
    };
  }

  static void paint(
    Canvas canvas,
    Size size,
    MascotPose pose,
    MascotEmote emote,
    double hover,
  ) {
    final k = glowOf(emote, hover);
    if (k <= 0) return;
    final at = tip[pose] ?? tip[MascotPose.idle]!;
    final c = Offset(at.dx * size.width, at.dy * size.height);
    final r = size.width * 0.045;
    canvas.drawCircle(
      c,
      r * (1 + 0.35 * k),
      Paint()
        ..color = ArtTones.eye.withValues(alpha: 0.5 * k)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.8),
    );
  }
}
