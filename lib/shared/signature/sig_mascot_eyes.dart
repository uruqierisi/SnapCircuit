import 'package:flutter/widgets.dart';
import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/app/theme/art_tones.dart';
import 'package:snap_circuit/shared/signature/sig_mascot_antenna.dart';
import 'package:snap_circuit/shared/signature/sig_mascot_emote.dart';

/// Ohmi's eye state for one frame (drawn by [MascotEyePainter]).
@immutable
class MascotEyes {
  const MascotEyes({
    this.look = Offset.zero,
    this.lid = 0,
    this.hover = 0,
    this.sway = 0,
  });

  /// Where the eyes look, each axis −1…1.
  final Offset look;

  /// Blink: 0 open … 1 shut.
  final double lid;

  /// Hover phase, −1…1.
  final double hover;

  /// Slow side-to-side lean of the whole body (radians), out of step with
  /// the hover so idle never loops visibly (Phase 18D).
  final double sway;
}

/// The visor of each pose, as fractions of the 640 px pose image: centre
/// and half-size (measured on the artwork).
const Map<MascotPose, Rect> mascotVisor = {
  MascotPose.idle: Rect.fromLTRB(0.360, 0.175, 0.690, 0.395),
  MascotPose.cheer: Rect.fromLTRB(0.382, 0.140, 0.712, 0.360),
  MascotPose.worried: Rect.fromLTRB(0.385, 0.180, 0.695, 0.410),
  MascotPose.point: Rect.fromLTRB(0.328, 0.160, 0.648, 0.400),
};

class MascotEyePainter extends CustomPainter {
  MascotEyePainter(this.eyes, this.pose, this.emote) : super(repaint: eyes);

  final ValueNotifier<MascotEyes> eyes;
  final MascotPose pose;
  final MascotEmote emote;

  @override
  void paint(Canvas canvas, Size size) {
    final e = eyes.value;
    MascotAntenna.paint(canvas, size, pose, emote, e.hover);
    final v = mascotVisor[pose] ?? mascotVisor[MascotPose.idle]!;
    final visor = Rect.fromLTRB(
      v.left * size.width,
      v.top * size.height,
      v.right * size.width,
      v.bottom * size.height,
    );
    final eyeW = visor.width * 0.17;
    final eyeH = visor.height * 0.42;
    final shift = Offset(
      e.look.dx * visor.width * 0.06,
      e.look.dy * visor.height * 0.07,
    );
    final glow = Paint()
      ..color = ArtTones.eye.withValues(alpha: 0.55)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, eyeW * 0.35);
    final fill = Paint()..color = ArtTones.eye;
    final core = Paint()..color = ArtTones.eyeCore;
    for (final side in const [-1, 1]) {
      final c =
          visor.center +
          Offset(side * visor.width * 0.21, -visor.height * 0.04) +
          shift;
      switch (pose) {
        case MascotPose.cheer when emote == MascotEmote.starstruck:
          MascotEmotes.starEye(canvas, c, eyeW * 0.85, glow);
        case MascotPose.cheer:
          _happy(canvas, c, eyeW, eyeH, fill, glow);
        case MascotPose.idle || MascotPose.point || MascotPose.worried
            when emote == MascotEmote.surprised:
          _round(canvas, c, eyeW * 1.12, eyeH * 1.1, 0, fill, glow, core);
          _brow(canvas, c - Offset(0, eyeH * 0.18), side, eyeW, eyeH, 0, fill);
        case MascotPose.idle || MascotPose.point || MascotPose.worried
            when emote == MascotEmote.sleepy:
          // Lids nearly shut, breathing slowly with the hover.
          _round(
            canvas,
            c,
            eyeW,
            eyeH,
            0.84 + 0.06 * e.hover,
            fill,
            glow,
            core,
          );
        case MascotPose.idle || MascotPose.point || MascotPose.worried
            when emote == MascotEmote.encouraging:
          if (side < 0) {
            _happy(canvas, c, eyeW * 0.9, eyeH, fill, glow);
          } else {
            _round(canvas, c, eyeW, eyeH, e.lid, fill, glow, core);
          }
        case MascotPose.idle || MascotPose.point || MascotPose.worried
            when emote == MascotEmote.relieved:
          _happy(canvas, c, eyeW, eyeH * 0.8, fill, glow);
        case MascotPose.idle || MascotPose.point || MascotPose.worried
            when emote == MascotEmote.sad:
          _sad(canvas, c, side, eyeW, eyeH, e.lid, fill, glow, core);
        case MascotPose.worried:
          _worried(
            canvas,
            c,
            side,
            eyeW * 0.9,
            eyeH * 0.8,
            e.lid,
            fill,
            glow,
            core,
          );
        case MascotPose.idle || MascotPose.point
            when emote == MascotEmote.focused:
          _round(canvas, c, eyeW, eyeH, 0.45 + 0.55 * e.lid, fill, glow, core);
          _brow(canvas, c, side, eyeW, eyeH, -0.18, fill);
        case MascotPose.idle || MascotPose.point
            when emote == MascotEmote.thinking:
          _round(
            canvas,
            c,
            eyeW,
            eyeH,
            side < 0 ? 0.55 : e.lid,
            fill,
            glow,
            core,
          );
          if (side > 0) _brow(canvas, c, side, eyeW, eyeH, 0.22, fill);
        case MascotPose.idle || MascotPose.point:
          _round(canvas, c, eyeW, eyeH, e.lid, fill, glow, core);
      }
    }
    final mouth = visor.center + Offset(0, visor.height * 0.26) + shift;
    switch (emote) {
      case MascotEmote.sad when pose != MascotPose.cheer:
        _arc(canvas, mouth, visor.width * 0.09, -0.5, fill);
      case MascotEmote.surprised when pose != MascotPose.cheer:
        canvas.drawCircle(
          mouth,
          visor.width * 0.04,
          _stroke(fill, visor.width * 0.025),
        );
      case MascotEmote.encouraging when pose != MascotPose.cheer:
        _arc(canvas, mouth, visor.width * 0.1, 0.55, fill);
      case MascotEmote.relieved when pose != MascotPose.cheer:
        _arc(canvas, mouth, visor.width * 0.08, 0.35, fill);
      case MascotEmote.sleepy when pose != MascotPose.cheer:
        _arc(canvas, mouth, visor.width * 0.05, 0.2, fill);
        _snooze(canvas, visor, e.hover, fill);
      case MascotEmote.thinking when pose != MascotPose.cheer:
        canvas.drawLine(
          mouth + Offset(-visor.width * 0.05, 0),
          mouth + Offset(visor.width * 0.07, -visor.height * 0.02),
          _stroke(fill, visor.width * 0.03),
        );
      default:
        break;
    }
    if (emote == MascotEmote.relieved) {
      // Phew: a drop beside the visor, sliding a little with the hover.
      MascotEmotes.drop(
        canvas,
        visor.topRight +
            Offset(visor.width * 0.04, visor.height * (0.22 + 0.04 * e.hover)),
        visor.height * 0.3,
        fill,
      );
    }
    if (pose == MascotPose.cheer) {
      // Relief is calm: a normal smile and no twinkles.
      final big = emote != MascotEmote.happy && emote != MascotEmote.relieved;
      _smile(
        canvas,
        visor.center + Offset(0, visor.height * 0.22) + shift,
        visor.width * (big ? 0.17 : 0.13),
        fill,
      );
      if (big) {
        // Twinkles beside the visor, pulsing with the hover.
        final phase = (e.hover + 1) / 4;
        MascotEmotes.twinkle(
          canvas,
          visor.topLeft + Offset(-visor.width * 0.06, visor.height * 0.1),
          visor.width * 0.1,
          phase,
        );
        MascotEmotes.twinkle(
          canvas,
          visor.topRight + Offset(visor.width * 0.08, visor.height * 0.3),
          visor.width * 0.07,
          phase + 0.5,
        );
      }
    }
  }

  void _round(
    Canvas canvas,
    Offset c,
    double w,
    double h,
    double lid,
    Paint fill,
    Paint glow,
    Paint core,
  ) {
    final open = (1 - lid).clamp(0.08, 1.0);
    final r = Rect.fromCenter(center: c, width: w, height: h * open);
    final eye = RRect.fromRectAndRadius(r, Radius.circular(w * 0.5));
    canvas
      ..drawRRect(eye.inflate(w * 0.12), glow)
      ..drawRRect(eye, fill);
    if (open > 0.5) {
      canvas.drawCircle(
        c + Offset(-w * 0.16, -h * open * 0.18),
        w * 0.16,
        core,
      );
    }
  }

  void _happy(
    Canvas canvas,
    Offset c,
    double w,
    double h,
    Paint fill,
    Paint glow,
  ) {
    final arc = Path()
      ..moveTo(c.dx - w * 0.75, c.dy + h * 0.12)
      ..quadraticBezierTo(
        c.dx,
        c.dy - h * 0.55,
        c.dx + w * 0.75,
        c.dy + h * 0.12,
      );
    final stroke = Paint()
      ..color = fill.color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = w * 0.42;
    canvas
      ..drawPath(
        arc,
        Paint()
          ..color = glow.color
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = w * 0.7
          ..maskFilter = glow.maskFilter,
      )
      ..drawPath(arc, stroke);
  }

  void _worried(
    Canvas canvas,
    Offset c,
    int side,
    double w,
    double h,
    double lid,
    Paint fill,
    Paint glow,
    Paint core,
  ) {
    _round(canvas, c + Offset(0, h * 0.12), w, h * 0.85, lid, fill, glow, core);
    final brow = Paint()
      ..color = fill.color
      ..strokeWidth = w * 0.22
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      c + Offset(-w * 0.6, -h * (side < 0 ? 0.42 : 0.62)),
      c + Offset(w * 0.6, -h * (side < 0 ? 0.62 : 0.42)),
      brow,
    );
  }

  /// Drooping eyes under brows that slope down and out.
  void _sad(
    Canvas canvas,
    Offset c,
    int side,
    double w,
    double h,
    double lid,
    Paint fill,
    Paint glow,
    Paint core,
  ) {
    final at = c + Offset(0, h * 0.14);
    _round(canvas, at, w, h * 0.75, 0.3 + 0.7 * lid, fill, glow, core);
    _brow(canvas, at, side, w, h, 0.3, fill);
  }

  /// A brow over the eye at [c]; [tilt] > 0 raises the inner end (sad,
  /// puzzled), < 0 lowers it (determined).
  void _brow(
    Canvas canvas,
    Offset c,
    int side,
    double w,
    double h,
    double tilt,
    Paint fill,
  ) {
    final y = c.dy - h * 0.62;
    canvas.drawLine(
      Offset(c.dx - side * w * 0.6, y - h * tilt),
      Offset(c.dx + side * w * 0.6, y + h * tilt),
      _stroke(fill, w * 0.22),
    );
  }

  /// A mouth arc of half-width [w]; [bend] > 0 smiles, < 0 frowns.
  void _arc(Canvas canvas, Offset c, double w, double bend, Paint fill) {
    final path = Path()
      ..moveTo(c.dx - w, c.dy)
      ..quadraticBezierTo(c.dx, c.dy + w * bend * 1.6, c.dx + w, c.dy);
    canvas.drawPath(path, _stroke(fill, w * 0.32));
  }

  /// Two small "z"s drifting up from the visor's top right.
  void _snooze(Canvas canvas, Rect visor, double hover, Paint fill) {
    for (final (i, size) in const [(0, 0.17), (1, 0.12)].indexed) {
      final (_, k) = size;
      final drift = ((hover + 1) / 2 + i * 0.5) % 1;
      final s = visor.width * k;
      final o =
          visor.topRight +
          Offset(
            visor.width * (0.02 + i * 0.12),
            -visor.height * (0.1 + 0.35 * drift + i * 0.3),
          );
      final z = Path()
        ..moveTo(o.dx, o.dy)
        ..lineTo(o.dx + s, o.dy)
        ..lineTo(o.dx, o.dy + s)
        ..lineTo(o.dx + s, o.dy + s);
      canvas.drawPath(
        z,
        _stroke(fill, s * 0.24)
          ..strokeJoin = StrokeJoin.round
          ..color = fill.color.withValues(alpha: 1 - drift * 0.7),
      );
    }
  }

  static Paint _stroke(Paint fill, double width) => Paint()
    ..color = fill.color
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeWidth = width;

  void _smile(Canvas canvas, Offset c, double w, Paint fill) {
    final path = Path()
      ..moveTo(c.dx - w, c.dy - w * 0.2)
      ..quadraticBezierTo(c.dx, c.dy + w * 0.7, c.dx + w, c.dy - w * 0.2);
    canvas.drawPath(
      path,
      Paint()
        ..color = fill.color
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = w * 0.3,
    );
  }

  @override
  bool shouldRepaint(MascotEyePainter old) =>
      old.pose != pose || old.emote != emote;
}
