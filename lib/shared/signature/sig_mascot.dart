import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/app/theme/art_tones.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/shared/signature/sig_mascot_emote.dart';

/// Ohmi, the lab-assistant robot (Phase 18.2, D-074). The body is
/// illustrated (four poses with a blank visor); the eyes are drawn here
/// so the character can blink, look around, and react.
///
/// Idle life: a gentle hover, a blink every few seconds, a glance now and
/// then, and an occasional "look at this" point. Tapping makes Ohmi cheer.
/// With [still] (reduced motion) the robot holds its idle pose, eyes open.
class SigMascot extends StatefulWidget {
  const SigMascot({
    required this.height,
    this.still = false,
    this.pose,
    this.onTap,
    this.seed = 7,
    this.emote = MascotEmote.happy,
    super.key,
  });

  final double height;
  final bool still;

  /// A fixed pose (celebrations, failure); null runs the idle cycle.
  final MascotPose? pose;

  /// Called when the player taps the robot (after it starts to cheer).
  final VoidCallback? onTap;

  /// Seed for the idle cycle, so tests are deterministic.
  final int seed;

  /// How strongly the cheer pose celebrates (victory treatments).
  final MascotEmote emote;

  @override
  State<SigMascot> createState() => _SigMascotState();
}

class _SigMascotState extends State<SigMascot>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_onTick);
  late final math.Random _random = math.Random(widget.seed);
  final ValueNotifier<_Eyes> _eyes = ValueNotifier(const _Eyes());
  MascotPose _idlePose = MascotPose.idle;
  Duration _now = Duration.zero;
  Duration _nextBlink = SigMotion.mascotFirstBlink;
  Duration _nextGlance = SigMotion.mascotFirstGlance;
  Duration _nextPoint = SigMotion.mascotFirstPoint;
  Duration? _blinkAt;
  Duration? _poseUntil;
  Offset _look = Offset.zero;
  Offset _lookTarget = Offset.zero;

  @override
  void initState() {
    super.initState();
    if (!widget.still) unawaited(_ticker.start());
  }

  @override
  void didUpdateWidget(SigMascot old) {
    super.didUpdateWidget(old);
    if (widget.still && _ticker.isActive) {
      _ticker.stop();
      _eyes.value = const _Eyes();
    } else if (!widget.still && !_ticker.isActive) {
      unawaited(_ticker.start());
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _eyes.dispose();
    super.dispose();
  }

  Duration _after(int minMs, int maxMs) =>
      _now + Duration(milliseconds: minMs + _random.nextInt(maxMs - minMs));

  void _onTick(Duration elapsed) {
    _now = elapsed;
    if (_now >= _nextBlink) {
      _blinkAt = _now;
      _nextBlink = _after(2600, 5600);
    }
    if (_now >= _nextGlance) {
      _lookTarget = _random.nextDouble() < 0.35
          ? Offset.zero
          : Offset(_random.nextDouble() * 2 - 1, _random.nextDouble() - 0.5);
      _nextGlance = _after(1800, 4200);
    }
    if (widget.pose == null && _now >= _nextPoint && _poseUntil == null) {
      _setPose(MascotPose.point, SigMotion.mascotPoint);
      _lookTarget = const Offset(1, -0.6);
      _nextPoint = _after(14000, 22000);
    }
    if (_poseUntil != null && _now >= _poseUntil!) {
      _poseUntil = null;
      _setPose(MascotPose.idle, null);
    }
    _look = Offset.lerp(_look, _lookTarget, 0.12) ?? _lookTarget;
    var lid = 0.0;
    final blinkAt = _blinkAt;
    if (blinkAt != null) {
      final t =
          (_now - blinkAt).inMicroseconds /
          SigMotion.mascotBlink.inMicroseconds;
      if (t >= 1) {
        _blinkAt = null;
      } else {
        lid = math.sin(math.pi * t);
      }
    }
    _eyes.value = _Eyes(
      look: _look,
      lid: lid,
      hover: math.sin(
        _now.inMilliseconds /
            SigMotion.mascotHover.inMilliseconds *
            2 *
            math.pi,
      ),
    );
  }

  void _setPose(MascotPose pose, Duration? hold) {
    if (!mounted) return;
    setState(() => _idlePose = pose);
    _poseUntil = hold == null ? null : _now + hold;
  }

  void _tap() {
    if (!widget.still) {
      _setPose(MascotPose.cheer, SigMotion.mascotCheer);
      _lookTarget = const Offset(0, -0.4);
    }
    widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    final pose = widget.pose ?? _idlePose;
    final h = widget.height;
    final body = ValueListenableBuilder<_Eyes>(
      valueListenable: _eyes,
      builder: (context, eyes, child) => Transform.translate(
        offset: Offset(0, eyes.hover * h * 0.012),
        child: child,
      ),
      child: SizedBox(
        width: h,
        height: h,
        // The eyes appear with the body, never before it has decoded.
        child: Image(
          image: ArtAssets.mascotImage(pose),
          fit: BoxFit.contain,
          gaplessPlayback: true,
          filterQuality: FilterQuality.medium,
          frameBuilder: (context, image, frame, sync) => frame == null && !sync
              ? const SizedBox.shrink()
              : Stack(
                  fit: StackFit.expand,
                  children: [
                    image,
                    CustomPaint(
                      painter: _EyePainter(_eyes, pose, widget.emote),
                    ),
                  ],
                ),
        ),
      ),
    );
    return Semantics(
      label: 'Ohmi, your lab robot',
      button: widget.onTap != null,
      onTap: widget.onTap == null ? null : _tap,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: widget.onTap == null ? null : _tap,
        child: RepaintBoundary(child: body),
      ),
    );
  }
}

@immutable
class _Eyes {
  const _Eyes({this.look = Offset.zero, this.lid = 0, this.hover = 0});

  /// Where the eyes look, each axis −1…1.
  final Offset look;

  /// Blink: 0 open … 1 shut.
  final double lid;

  /// Hover phase, −1…1.
  final double hover;
}

/// The visor of each pose, as fractions of the 640 px pose image: centre
/// and half-size (measured on the artwork).
const Map<MascotPose, Rect> _visor = {
  MascotPose.idle: Rect.fromLTRB(0.360, 0.175, 0.690, 0.395),
  MascotPose.cheer: Rect.fromLTRB(0.382, 0.140, 0.712, 0.360),
  MascotPose.worried: Rect.fromLTRB(0.385, 0.180, 0.695, 0.410),
  MascotPose.point: Rect.fromLTRB(0.328, 0.160, 0.648, 0.400),
};

class _EyePainter extends CustomPainter {
  _EyePainter(this.eyes, this.pose, this.emote) : super(repaint: eyes);

  final ValueNotifier<_Eyes> eyes;
  final MascotPose pose;
  final MascotEmote emote;

  @override
  void paint(Canvas canvas, Size size) {
    final e = eyes.value;
    final v = _visor[pose] ?? _visor[MascotPose.idle]!;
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
        case MascotPose.idle || MascotPose.point:
          _round(canvas, c, eyeW, eyeH, e.lid, fill, glow, core);
      }
    }
    if (pose == MascotPose.cheer) {
      final big = emote != MascotEmote.happy;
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
  bool shouldRepaint(_EyePainter old) => old.pose != pose || old.emote != emote;
}
