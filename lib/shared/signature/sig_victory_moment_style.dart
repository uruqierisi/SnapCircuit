import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/game/feel/signature_moment.dart';
import 'package:snap_circuit/services/audio/sig_feedback.dart';
import 'package:snap_circuit/shared/signature/sig_mascot_emote.dart';

/// When the moment and the streak meter play on the victory timeline
/// (fractions of the sequence, brief §10.1 steps 7 and 9).
abstract final class SigMomentTimeline {
  /// The primary achievement, right after the last star lands.
  static const double momentStart = 0.45;
  static const double momentLength = 0.12;

  /// The streak meter fills after the coins land.
  static const double streakStart = 0.78;
  static const double streakLength = 0.16;
}

/// The sound of a moment as it appears.
SigSound momentSound(SignatureMoment m) => switch (m) {
  SignatureMoment.perfect => SigSound.momentPerfect,
  SignatureMoment.overcharged => SigSound.momentOvercharged,
  SignatureMoment.clutch ||
  SignatureMoment.powerSurge ||
  SignatureMoment.brilliant ||
  SignatureMoment.onFire ||
  SignatureMoment.cleanCircuit => SigSound.momentAccent,
};

/// The accent colour of a moment (a material hue, never a channel).
Color momentColour(SignatureMoment m, SignaturePalette p) => switch (m) {
  SignatureMoment.overcharged => p.materials[2],
  SignatureMoment.perfect || SignatureMoment.brilliant => p.gold,
  SignatureMoment.clutch => p.materials[1],
  SignatureMoment.powerSurge => p.materials[0],
  SignatureMoment.onFire => p.materials[5],
  SignatureMoment.cleanCircuit => p.materials[3],
};

/// How a headline achievement restyles the victory (brief §10.2): the
/// panel rim and Ohmi's halo take its colour and Ohmi reacts with its
/// emote. Only PERFECT, CLUTCH and OVERCHARGED are variants; every other
/// win keeps its difficulty's look, so effects never stack.
typedef VictoryVariant = ({Color accent, MascotEmote emote});

VictoryVariant? victoryVariant(
  MomentPick? pick,
  SignaturePalette p, {
  bool milestone = false,
}) => switch (pick?.primary) {
  SignatureMoment.perfect => (accent: p.gold, emote: MascotEmote.starstruck),
  SignatureMoment.overcharged => (
    accent: p.materials[2],
    emote: MascotEmote.starstruck,
  ),
  // Surprised in play on the last move; relieved on the victory.
  SignatureMoment.clutch => (
    accent: p.materials[1],
    emote: MascotEmote.relieved,
  ),
  // A Living World milestone with no other headline (§10.2).
  null when milestone => (accent: p.accent, emote: MascotEmote.proud),
  _ => null,
};
