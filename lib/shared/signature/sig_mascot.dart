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
    this.drowsyAfter,
    super.key,
  });

  /// Where Ohmi looks (each axis −1…1), overriding the idle glances: at
  /// the wheel, the crate, the reward (Phase 18C).
  final Offset? look;

  /// When set, Ohmi dozes off after this long without a tap (Home only,
  /// Phase 18D); a tap wakes Ohmi with a start.
  final Duration? drowsyAfter;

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
  Duration _lastTap = Duration.zero;
  Duration? _wokeAt;
  MascotEmote? _mood;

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
      // Now and then a quick double blink, so the rhythm never repeats.
      _nextBlink = _random.nextDouble() < 0.2
          ? _now + SigMotion.mascotBlink * 2
          : _after(2600, 5600);
    }
    _moodAt(_now);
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
      sway: _mood == MascotEmote.sleepy
          ? 0.035
          : 0.018 * math.sin(_now.inMilliseconds / 1000 * 0.83 + 1.1),
    );
  }

  /// Dozing after [SigMascot.drowsyAfter] without a tap, startled awake.
  void _moodAt(Duration now) {
    final drowsy = widget.drowsyAfter;
    final woke = _wokeAt;
    final mood = woke != null && now - woke < SigMotion.mascotCheer
        ? MascotEmote.surprised
        : drowsy != null && now - _lastTap >= drowsy
        ? MascotEmote.sleepy
        : null;
    if (mood != _mood && mounted) setState(() => _mood = mood);
  }

  void _setPose(MascotPose pose, Duration? hold) {
    if (!mounted) return;
    setState(() => _idlePose = pose);
    _poseUntil = hold == null ? null : _now + hold;
  }

  void _tap() {
    if (_mood == MascotEmote.sleepy) _wokeAt = _now;
    _lastTap = _now;
    if (!widget.still && _wokeAt != _now) {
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
        child: Transform.rotate(
          angle: eyes.sway,
          alignment: Alignment.bottomCenter,
          child: child,
        ),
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
                      painter: MascotEyePainter(
                        _eyes,
                        pose,
                        _mood ?? widget.emote,
                      ),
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
