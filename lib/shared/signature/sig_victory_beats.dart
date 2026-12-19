import 'package:snap_circuit/game/levels/level_prestige.dart';
import 'package:snap_circuit/services/audio/sig_feedback.dart';
import 'package:snap_circuit/shared/signature/sig_layers.dart';
import 'package:snap_circuit/shared/signature/sig_victory.dart';

/// The sounds of the victory sequence, tied to its timeline: the fanfare,
/// one chime per star as it lands, and a coin tick as coins arrive.
abstract final class SigVictoryBeats {
  /// Coins shown on the flight (the visual count, not the reward).
  static const int flightCoins = 7;

  /// Share of the coin flight that has landed at sequence progress [t].
  static double flown(double t) => SigCoinFlight.arrived(
    SigVictoryTimeline.phase(
      t,
      SigVictoryTimeline.coinStart,
      SigVictoryTimeline.coinEnd,
    ),
    flightCoins,
  );

  /// Sounds whose moment lies in (`from`, `to`].
  static List<SigSound> between(
    double from,
    double to, {
    required int stars,
    required int reward,
    LevelPrestige prestige = LevelPrestige.normal,
  }) {
    bool crossed(double at) => from < at && to >= at;
    return [
      // Each prestige has its own fanfare (Part 2 §7).
      if (crossed(0.01))
        switch (prestige) {
          LevelPrestige.normal => SigSound.victory,
          LevelPrestige.hard => SigSound.victoryHard,
          LevelPrestige.superHard => SigSound.victorySuperHard,
        },
      for (var i = 0; i < stars; i++)
        if (crossed(
          SigVictoryTimeline.starStart(i) + SigVictoryTimeline.starLength * 0.6,
        ))
          SigSound.star,
      if (reward > 0 && flown(to) > flown(from)) SigSound.coin,
    ];
  }
}
