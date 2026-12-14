import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/cosmetics/cosmetics_state.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/levels/campaign_structure.dart';
import 'package:snap_circuit/game/progression/achievements.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/progress_view.dart';

/// Phase 17.7 achievements are derived from the real save only.
void main() {
  ProgressView view(int levels, int stars) => ProgressView(
    levels: CampaignStructure.levels,
    unlockedLevel: (levels + 1).clamp(1, CampaignStructure.levels),
    stars: [
      for (var l = 1; l <= CampaignStructure.levels; l++)
        l <= levels ? stars : 0,
    ],
  );
  final player = PlayerState.initial(EconomyConfig.standard, nowMs: 0);

  test('a new player has no medals and sees the first goals', () {
    final all = Achievements.of(player, view(0, 0));
    expect(all, hasLength(8));
    expect(Achievements.medals(all), 0);
    expect(all.first.next, 25);
    expect(Achievements.maxMedals, 24);
  });

  test('tiers follow the real counts, gold has no next goal', () {
    final s = Achievements.of(player, view(300, 3));
    final runner = s.firstWhere((a) => a.achievement.id == 'runner');
    expect(runner.value, 300);
    expect(runner.tier, AchievementTier.silver);
    expect(runner.next, 2500);
    final stars = s.firstWhere((a) => a.achievement.id == 'stars');
    expect(stars.value, 900);
    expect(stars.tier, AchievementTier.bronze);
    final looks = Achievements.statusOf(
      Achievements.all.last,
      player.copyWith(
        cosmetics: CosmeticsState(
          owned: {'frame.gold', 'board.steel', 'world.1'},
        ),
      ),
      view(0, 0),
    );
    expect(looks.value, 3);
    expect(looks.tier, AchievementTier.bronze);
    final full = Achievements.of(player, view(10000, 3));
    final perfect = full.firstWhere((a) => a.achievement.id == 'perfect');
    expect(perfect.tier, AchievementTier.gold);
    expect(perfect.next, isNull);
  });
}
