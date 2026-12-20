import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/shared/signature/sig_mascot.dart';
import 'package:snap_circuit/shared/signature/sig_mascot_emote.dart';

/// What Ohmi is doing in a scene (Phase 18C). Each act is a pose from the
/// approved art, a face drawn on the visor and a body motion, so the
/// character stays the approved design while it reacts.
enum OhmiAct {
  /// Hovering, glancing around.
  idle,

  /// Leaning into a machine, determined (starting the spin, charging a
  /// crate).
  operate,

  /// Following something with the eyes (the spinning wheel, the lid).
  watch,

  /// A happy hop (an ordinary reward).
  cheer,

  /// Star eyes and a bigger hop (a major reward, a surge crate).
  celebrate,

  /// Arms up, beaming at a delivered item (purchase, Journey).
  present,

  /// Head tilted, one eye squinting.
  think,

  /// Slumped, drooping eyes (a lost level).
  sad,

  /// Hands together, trembling a little (low moves).
  worried,

  /// Pointing, leaning in (a new device).
  discover,

  /// Chest out, twinkles (a collection milestone).
  proud,

  /// Dozing, heavy lids and drifting "z"s (Phase 18D).
  sleepy,

  /// A wink and a nod: "you've got this" (Phase 18D).
  encourage,
}

/// Ohmi performing an [OhmiAct]. [time] (seconds) drives the body motion
/// from the scene's own clock, so no extra ticker runs; [look] aims the
/// eyes. With [still] (reduced motion) the body holds its pose.
class SigOhmiActor extends StatelessWidget {
  const SigOhmiActor({
    required this.act,
    required this.height,
    this.time = 0,
    this.look,
    this.mirror = false,
    this.still = false,
    super.key,
  });

  final OhmiAct act;
  final double height;
  final double time;
  final Offset? look;

  /// Faces the other way (the art faces right).
  final bool mirror;
  final bool still;

  static MascotPose poseOf(OhmiAct act) => switch (act) {
    OhmiAct.idle ||
    OhmiAct.watch ||
    OhmiAct.think ||
    OhmiAct.sleepy ||
    OhmiAct.encourage => MascotPose.idle,
    OhmiAct.operate || OhmiAct.discover => MascotPose.point,
    OhmiAct.cheer || OhmiAct.celebrate || OhmiAct.present => MascotPose.cheer,
    OhmiAct.proud => MascotPose.cheer,
    OhmiAct.sad || OhmiAct.worried => MascotPose.worried,
  };

  static MascotEmote emoteOf(OhmiAct act) => switch (act) {
    OhmiAct.operate => MascotEmote.focused,
    OhmiAct.think => MascotEmote.thinking,
    OhmiAct.sad => MascotEmote.sad,
    // The device switching on in front of Ohmi (Part 2 §9).
    OhmiAct.discover => MascotEmote.surprised,
    OhmiAct.celebrate => MascotEmote.starstruck,
    OhmiAct.proud => MascotEmote.proud,
    OhmiAct.sleepy => MascotEmote.sleepy,
    OhmiAct.encourage => MascotEmote.encouraging,
    _ => MascotEmote.happy,
  };

  /// The body motion at [t] seconds: offset (fractions of the height),
  /// lean (radians) and scale.
  static ({Offset shift, double lean, double scale}) motionOf(
    OhmiAct act,
    double t,
  ) => switch (act) {
    OhmiAct.operate => (
      shift: Offset(0.02, 0.012 * math.sin(t * 11)),
      lean: 0.1,
      scale: 1.0,
    ),
    OhmiAct.watch => (shift: Offset.zero, lean: -0.03, scale: 1.0),
    OhmiAct.cheer => (
      shift: Offset(0, -0.07 * math.sin(t * 5.2).abs()),
      lean: 0.03 * math.sin(t * 2.6),
      scale: 1.0,
    ),
    OhmiAct.celebrate => (
      shift: Offset(0, -0.11 * math.sin(t * 5.6).abs()),
      lean: 0.06 * math.sin(t * 2.8),
      scale: 1.03,
    ),
    OhmiAct.present => (
      shift: Offset(0, -0.02 * math.sin(t * 3).abs()),
      lean: 0.04,
      scale: 1.02,
    ),
    OhmiAct.think => (
      shift: Offset.zero,
      lean: -0.08 + 0.02 * math.sin(t * 1.4),
      scale: 1.0,
    ),
    OhmiAct.sad => (shift: const Offset(0, 0.05), lean: 0.04, scale: 0.97),
    OhmiAct.worried => (
      shift: Offset(0.004 * math.sin(t * 22), 0.02),
      lean: 0.0,
      scale: 0.99,
    ),
    OhmiAct.discover => (
      shift: const Offset(0.02, 0),
      lean: 0.07,
      scale: 1 + 0.02 * math.sin(t * 4),
    ),
    OhmiAct.proud => (shift: const Offset(0, -0.015), lean: -0.03, scale: 1.05),
    OhmiAct.idle => (shift: Offset.zero, lean: 0.0, scale: 1.0),
    OhmiAct.sleepy => (
      shift: Offset(0, 0.03 + 0.01 * math.sin(t * 1.3)),
      lean: 0.05,
      scale: 0.99,
    ),
    OhmiAct.encourage => (
      shift: Offset(0, -0.015 * math.sin(t * 4.2).abs()),
      lean: -0.03,
      scale: 1.0,
    ),
  };

  @override
  Widget build(BuildContext context) {
    final m = still
        ? (shift: Offset.zero, lean: 0.0, scale: 1.0)
        : motionOf(act, time);
    final h = height;
    Widget body = SigMascot(
      height: h,
      still: still,
      pose: poseOf(act),
      emote: emoteOf(act),
      look: look,
    );
    if (mirror) {
      body = Transform.flip(flipX: true, child: body);
    }
    final side = mirror ? -1.0 : 1.0;
    return SizedBox(
      width: h,
      height: h,
      child: Transform.translate(
        offset: Offset(m.shift.dx * h * side, m.shift.dy * h),
        child: Transform.rotate(
          angle: m.lean * side,
          alignment: Alignment.bottomCenter,
          child: Transform.scale(
            scale: m.scale,
            alignment: Alignment.bottomCenter,
            child: body,
          ),
        ),
      ),
    );
  }
}
