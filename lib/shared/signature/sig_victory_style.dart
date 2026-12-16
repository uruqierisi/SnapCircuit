import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/app/theme/victory_tones.dart';
import 'package:snap_circuit/game/levels/level_prestige.dart';
import 'package:snap_circuit/shared/signature/sig_mascot_emote.dart';

/// How each level prestige presents its victory (Phase 18.11). Only the
/// presentation differs: rewards and rules come from the level as before.
extension SigVictoryStyle on LevelPrestige {
  VictoryTone get tone => switch (this) {
    LevelPrestige.normal => VictoryTones.normal,
    LevelPrestige.hard => VictoryTones.hard,
    LevelPrestige.superHard => VictoryTones.superHard,
  };

  /// The illustrated ribbon behind the title.
  String get ribbonArt => switch (this) {
    LevelPrestige.normal => ArtAssets.reward('ribbon'),
    LevelPrestige.hard => ArtAssets.reward('ribbon_hard'),
    LevelPrestige.superHard => ArtAssets.reward('ribbon_super'),
  };

  /// The persistent title on the ribbon; level 0 is the daily challenge.
  String title(int level) => switch (this) {
    _ when level == 0 => 'DAILY CHALLENGE COMPLETE',
    LevelPrestige.normal => 'LEVEL $level COMPLETE',
    LevelPrestige.hard => 'HARD LEVEL COMPLETE',
    LevelPrestige.superHard => 'SUPER HARD LEVEL COMPLETE',
  };

  /// The level line under a prestige ribbon (normal names it in [title]).
  String? caption(int level) =>
      this == LevelPrestige.normal || level == 0 ? null : 'LEVEL $level';

  /// Lightning arcs along the panel's top edge (normal: a travelling glint).
  int get arcs => switch (this) {
    LevelPrestige.normal => 0,
    LevelPrestige.hard => 3,
    LevelPrestige.superHard => 5,
  };

  /// Rays behind the stars.
  int get rays => 12 + index * 4;

  /// Width of the panel's top rim.
  double get rim => 3 + index * 1.0;

  /// Ohmi's hop, as a fraction of its height (0: a single settle).
  double get hop => switch (this) {
    LevelPrestige.normal => 0.03,
    LevelPrestige.hard => 0.06,
    LevelPrestige.superHard => 0.08,
  };

  MascotEmote get emote => switch (this) {
    LevelPrestige.normal => MascotEmote.happy,
    LevelPrestige.hard => MascotEmote.proud,
    LevelPrestige.superHard => MascotEmote.starstruck,
  };
}
