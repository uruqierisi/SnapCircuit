import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/levels/campaign_segment.dart';
import 'package:snap_circuit/game/levels/campaign_structure.dart';
import 'package:snap_circuit/game/levels/levels.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/progress_state.dart';
import 'package:snap_circuit/game/save/save_codec.dart';
import 'package:snap_circuit/services/storage/save_repository.dart';

import 'fake_save_store.dart';

/// Existing saves across the 100 → 10,000 level expansion (Phase 16).
void main() {
  final v1 = Campaign.parse(
    File('assets/levels/campaign_v1.json').readAsStringSync(),
  );
  final full = v1.withLength(CampaignStructure.levels);
  final segment2 = CampaignSegment.parse(
    File(CampaignSegment.assetPath(2)).readAsStringSync(),
    segment: 2,
  );
  const config = EconomyConfig.standard;

  PlayerState finishedHundred() =>
      PlayerState.initial(config, nowMs: 1000).copyWith(
        progress: ProgressState(
          unlockedLevel: 100,
          bestStars: {
            for (var n = 1; n <= 100; n++) CampaignStructure.levelId(n): 3,
          },
          attemptCounter: 140,
        ),
      );

  test('a save that finished level 100 continues at level 101', () {
    final text = SaveCodec.encodeText(finishedHundred());
    final loaded = SaveCodec.decodeText(text, full);
    expect(loaded.state.progress.unlockedLevel, 101);
    expect(loaded.state.progress.bestStars, hasLength(100));
    expect(loaded.state.progress.attemptCounter, 140);
    expect(loaded.state.wallet, finishedHundred().wallet);
  });

  test('the same save in the 100-level campaign is unchanged', () {
    final text = SaveCodec.encodeText(finishedHundred());
    expect(SaveCodec.decodeText(text, v1).state.progress.unlockedLevel, 100);
  });

  test('progress partway through is never advanced past unplayed levels', () {
    final player = finishedHundred().copyWith(
      progress: ProgressState(
        unlockedLevel: 42,
        bestStars: {
          for (var n = 1; n <= 41; n++) CampaignStructure.levelId(n): 2,
        },
      ),
    );
    final loaded = SaveCodec.decodeText(SaveCodec.encodeText(player), full);
    expect(loaded.state.progress.unlockedLevel, 42);
  });

  test('an attempt at level 150 survives a restart (its segment is '
      'loaded before decoding)', () async {
    final withSegment = full.withSegment(segment2);
    final player = finishedHundred().copyWith(
      progress: ProgressState(
        unlockedLevel: 150,
        bestStars: {
          for (var n = 1; n <= 149; n++) CampaignStructure.levelId(n): 1,
        },
      ),
    );
    final started = player.startLevel(withSegment, 150, config, nowMs: 2000);
    final active = (started as PlayerUpdated).state;
    expect(active.active?.levelId, 'c150');

    final store = FakeSaveStore();
    final repo = SaveRepository(store, config, () => 3000);
    await repo.save(active);
    expect(SaveRepository.referencedLevels(store.primary!), contains(150));

    final prepared = await repo.load(
      full,
      prepare: (levels) async =>
          levels.any((n) => n > 100) ? withSegment : full,
    );
    expect(prepared.discardedAttempt, isFalse);
    expect(prepared.state.active?.levelId, 'c150');
    expect(prepared.state.active?.attemptId, active.active?.attemptId);

    // Without the segment the attempt would look stale: the reason the
    // repository prepares segments first.
    final unprepared = await repo.load(full);
    expect(unprepared.discardedAttempt, isTrue);
  });
}
