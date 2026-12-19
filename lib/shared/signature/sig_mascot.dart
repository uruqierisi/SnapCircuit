import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/shared/signature/sig_mascot_emote.dart';
import 'package:snap_circuit/shared/signature/sig_mascot_eyes.dart';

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
    this.look,
    super.key,
  });

  /// Where Ohmi looks (each axis −1…1), overriding the idle glances: at
  /// the wheel, the crate, the reward (Phase 18C).
  final Offset? look;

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
  final ValueNotifier<MascotEyes> _eyes = ValueNotifier(const MascotEyes());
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
      _eyes.value = const MascotEyes();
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
    final target = widget.look ?? _lookTarget;
    _look = Offset.lerp(_look, target, 0.12) ?? target;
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
    _eyes.value = MascotEyes(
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
    final body = ValueListenableBuilder<MascotEyes>(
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
                      painter: MascotEyePainter(_eyes, pose, widget.emote),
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
