import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/levels/campaign_structure.dart';
import 'package:snap_circuit/game/progression/progress_state.dart';
import 'package:snap_circuit/game/progression/progress_view.dart';
import 'package:snap_circuit/game/progression/world_power.dart';

import '../../helpers/pump_app.dart';

void main() {
  test('the first sector has the brief milestones, one object each', () {
    expect(WorldPower.milestones.take(10).map((m) => m.levels), [
      1,
      3,
      5,
      10,
      15,
      20,
      30,
      50,
      75,
      100,
    ]);
    expect(
      WorldPower.milestones.map((m) => m.part).toSet(),
      hasLength(WorldPart.values.length),
    );
    expect(WorldPower.milestones.last.levels, CampaignStructure.levelsPerWorld);
  });

  test('a new world is dark and the first clear powers the emblem', () {
    expect(const WorldPower(0).lit, isEmpty);
    expect(const WorldPower(0).next?.part, WorldPart.emblem);
    expect(const WorldPower(1).lit, [WorldPart.emblem]);
    expect(const WorldPower(4).toNext, 1);
    expect(const WorldPower(4).next?.title, 'REACTOR ONLINE!');
    expect(const WorldPower(500).next, isNull);
    expect(const WorldPower(500).toNext, 0);
    expect(const WorldPower(12).powers(WorldPart.district), isTrue);
    expect(const WorldPower(12).powers(WorldPart.rimWest), isFalse);
  });

  test('reaching a milestone is reported once, with its copy', () {
    expect(
      const WorldPower(5).reachedSince(const WorldPower(4))?.title,
      'REACTOR ONLINE!',
    );
    expect(const WorldPower(6).reachedSince(const WorldPower(5)), isNull);
    // A replay does not change the count, so it reaches nothing.
    expect(const WorldPower(5).reachedSince(const WorldPower(5)), isNull);
  });

  test('derived from real campaign progress in the current world', () {
    final campaign = bundledCampaign();
    final fresh = ProgressView.of(
      ProgressState(unlockedLevel: 1, bestStars: {}),
      campaign,
    );
    expect(WorldPower.of(fresh.completedIn, fresh.current).cleared, 0);
    final mid = ProgressView.of(
      ProgressState(
        unlockedLevel: 12,
        bestStars: {
          for (var n = 1; n <= 11; n++) CampaignStructure.levelId(n): 2,
        },
      ),
      campaign,
    );
    final power = WorldPower.of(mid.completedIn, mid.current);
    expect(power.cleared, 11);
    expect(power.lit.last, WorldPart.district);
  });

  test('Home status names what is restored and the next change', () {
    expect(
      const WorldPower(0).status,
      'NO POWER YET · 1 LEVEL TO FIRST CIRCUIT LIVE',
    );
    expect(
      const WorldPower(5).status,
      'REACTOR ONLINE · 5 LEVELS TO DISTRICT ONLINE',
    );
    expect(const WorldPower(500).status, 'WORLD RESTORED');
  });
}
