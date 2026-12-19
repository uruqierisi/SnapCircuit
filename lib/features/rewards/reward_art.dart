import 'package:flutter/widgets.dart';
import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/game/progression/reward_delta.dart';
import 'package:snap_circuit/shared/signature/booster_label.dart';

/// How strongly a reward is presented (Phase 18B shared reward system).
enum RewardIntensity {
  /// A quick reveal and counter (daily coins, single journey reward).
  small,

  /// Large art, an energy pulse, a satisfying collection (store, spin).
  standard,

  /// Several items, coordinated light, Ohmi celebrates (crates, claim all).
  major,

  /// Distinctive, gold-lit, for milestones.
  milestone;

  bool get rays => this != small;
  bool get ohmi => this == major || this == milestone;
}

/// Art and words for one [RewardLine].
abstract final class RewardArt {
  /// Decoded width of reward art: sharp at about 110 dp on a 3× screen.
  static const int decode = 320;

  /// The illustration of [line]: a coin pile, pouch or vault by amount, a
  /// heart, or the booster's own art.
  static String asset(RewardLine line) => switch (line) {
    CoinsLine(:final amount) => ArtAssets.reward(
      amount <= 60
          ? 'coin_pile'
          : amount <= 200
          ? 'coin_pouch'
          : 'coin_vault',
    ),
    LivesLine() => ArtAssets.reward('lives_refill'),
    BoosterLine(:final booster) => ArtAssets.reward('booster_${booster.code}'),
  };

  static ImageProvider image(RewardLine line) =>
      ResizeImage(AssetImage(asset(line)), width: decode);

  /// The big quantity: "+120" for coins, "×2" for items.
  static String quantity(RewardLine line) => switch (line) {
    CoinsLine(:final amount) => '+$amount',
    LivesLine(:final amount) => '+$amount',
    BoosterLine(:final amount) => '×$amount',
  };

  /// The caption under the art.
  static String label(RewardLine line) => switch (line) {
    CoinsLine() => 'COINS',
    LivesLine(:final amount) => amount == 1 ? 'LIFE' : 'LIVES',
    BoosterLine(:final booster) => booster.label.toUpperCase(),
  };

  /// What a screen reader hears.
  static String spoken(RewardLine line) => switch (line) {
    CoinsLine(:final amount) => '$amount coins',
    LivesLine(:final amount) => amount == 1 ? '1 life' : '$amount lives',
    BoosterLine(:final booster, :final amount) => '$amount ${booster.label}',
  };

  /// "120 coins, 1 Hammer".
  static String summary(List<RewardLine> lines) => lines.map(spoken).join(', ');
}
