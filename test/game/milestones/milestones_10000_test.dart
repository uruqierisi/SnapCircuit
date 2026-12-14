import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/events/event_config.dart';
import 'package:snap_circuit/game/levels/campaign.dart';
import 'package:snap_circuit/game/levels/campaign_structure.dart';
import 'package:snap_circuit/game/milestones/milestone.dart';
import 'package:snap_circuit/game/progression/player_celebrations.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/progress_state.dart';
import 'package:snap_circuit/game/save/save_codec.dart';

/// Milestones of the 10,000-level campaign (Phase 16, D-070).
void main() {
  final v1 = Campaign.parse(
    File('assets/levels/campaign_v1.json').readAsStringSync(),
  );
  final campaign = v1.withLength(CampaignStructure.levels);
  const events = EventConfig.standard;

  PlayerState cleared(int n, {Set<String> celebrated = const {}}) =>
      PlayerState.initial(EconomyConfig.standard, nowMs: 0).copyWith(
        progress: ProgressState(
          unlockedLevel: (n + 1).clamp(1, CampaignStructure.levels),
          bestStars: {
            for (var i = 1; i <= n; i++) CampaignStructure.levelId(i): 2,
          },
        ),
        celebrated: celebrated,
      );

  List<String> keys(PlayerState p) =>
      p.pendingCelebrations(campaign, events).map((m) => m.key).toList();

  test('the first 100 levels keep exactly their original milestones', () {
    final old = cleared(99)
        .pendingCelebrations(v1, events)
        .map((m) => m.key)
        .toList();
    expect(keys(cleared(99)), old);
    expect(old.where((k) => k.startsWith('sector:')), hasLength(9));
  });

  test('original sector milestones count the original ten sectors', () {
    // Regression: with 10,000 levels the card drew 1,000 progress segments.
    final sectors = cleared(99)
        .pendingCelebrations(campaign, events)
        .whereType<SectorMilestone>()
        .toList();
    expect(sectors, hasLength(9));
    expect(sectors.map((m) => m.sectors).toSet(), {10});
  });

  test('an updated save that finished the original campaign sees only '
      'what is new: sector 2 of world 1', () {
    // Everything presented before the update, as saved by v1.
    final before = cleared(100);
    final shown = {
      for (final m in before.pendingCelebrations(v1, events)) m.key,
    };
    expect(shown, contains('campaign'));
    final updated = SaveCodec.decodeText(
      SaveCodec.encodeText(before.copyWith(celebrated: shown)),
      campaign,
    ).state;
    expect(updated.progress.unlockedLevel, 101);
    final pending = updated.pendingCelebrations(campaign, events);
    expect(pending.map((m) => m.key), ['zone:1']);
    final zone = pending.single as ZoneMilestone;
    expect(zone.firstLevel, 101);
    expect(zone.lastLevel, 200);
    expect(zone.world, 0);
    expect(zone.inWorld, 1);
  });

  test('worlds replace the sector milestone that opens them', () {
    final all = keys(cleared(500));
    expect(all, contains('world:1'));
    expect(all.where((k) => k.startsWith('zone:')), hasLength(4));
    expect(all, isNot(contains('zone:5')));
  });

  test('landmarks at 1,000 / 2,500 / 5,000 / 7,500 and the full campaign', () {
    expect(keys(cleared(999)), isNot(contains('landmark:1000')));
    expect(keys(cleared(1000)), contains('landmark:1000'));
    final late = keys(cleared(7500));
    for (final l in [1000, 2500, 5000, 7500]) {
      expect(late, contains('landmark:$l'));
    }
    final done = keys(cleared(CampaignStructure.levels));
    expect(done, contains('campaign:10000'));
    expect(done, isNot(contains('campaign')));
    expect(done.where((k) => k.startsWith('world:')), hasLength(19));
    expect(done.where((k) => k.startsWith('zone:')), hasLength(99 - 19));
  });

  test('each milestone is presented once', () {
    final p = cleared(1000);
    final pending = p.pendingCelebrations(campaign, events);
    final after = p.markCelebrated(pending);
    expect(after.pendingCelebrations(campaign, events), isEmpty);
    expect(pending.map((m) => m.key).toSet(), hasLength(pending.length));
  });
}
