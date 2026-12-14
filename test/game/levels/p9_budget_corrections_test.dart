import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/levels/campaign_segment.dart';
import 'package:snap_circuit/game/levels/campaign_structure.dart';
import 'package:snap_circuit/game/levels/levels.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/progress_state.dart';
import 'package:snap_circuit/game/save/save_codec.dart';
import 'package:snap_circuit/game/solver/solver.dart';

/// Phase 17 P9 (owner decision): 57 levels with a proven optimum below
/// their stored witness got a corrected solution, budget and stars; the
/// puzzle itself is unchanged and saved attempts still resume.
void main() {
  CampaignSegment segment(int s) => CampaignSegment.parse(
    File(CampaignSegment.assetPath(s)).readAsStringSync(),
    segment: s,
  );
  LevelDefinition level(int n) =>
      segment(CampaignStructure.segmentOf(n)).levels[(n - 1) % 100];

  // Audit evidence (docs/PHASE17_DIFFICULTY_AUDIT.md G11): stored → optimum.
  const samples = {2060: 7, 4120: 8, 4587: 7, 6217: 6, 9709: 8, 127: 13};

  test('corrected levels store their proven optimum and a budget derived '
      'from it', () {
    for (final MapEntry(key: n, value: optimum) in samples.entries) {
      final l = level(n);
      expect(l.solution.cost, optimum, reason: 'c$n');
      expect(l.solution.costIsProvenMinimum, isTrue, reason: 'c$n');
      expect(l.validation.solverStatus, 'optimal', reason: 'c$n');
      expect(
        l.moveBudget,
        MoveBudgetPolicy.budgetFor(
          optimum,
          l.difficulty,
          costIsProvenMinimum: true,
        ),
        reason: 'c$n',
      );
      expect(
        l.stars,
        MoveBudgetPolicy.starsFor(
          optimum,
          l.difficulty,
          costIsProvenMinimum: true,
        ),
      );
      // The stored solution really is reachable in that many taps.
      expect(rotationCost(l.puzzle.board, l.solution.board), optimum);
    }
  });

  test('corrected segments carry content version 3, others stay 2', () {
    expect(segment(CampaignStructure.segmentOf(2060)).version, 3);
    expect(segment(CampaignStructure.segmentOf(9709)).version, 3);
    expect(segment(2).version, 3); // level 127 and 160
    expect(segment(5).version, 2); // levels 401–500: none corrected
  });

  test('an attempt saved under the old budget resumes with that budget', () {
    const config = EconomyConfig.standard;
    final v1 = Campaign.parse(
      File('assets/levels/campaign_v1.json').readAsStringSync(),
    );
    final campaign = v1
        .withLength(CampaignStructure.levels)
        .withSegment(segment(CampaignStructure.segmentOf(2060)));
    final player = PlayerState.initial(config, nowMs: 1000).copyWith(
      progress: ProgressState(
        unlockedLevel: 2060,
        bestStars: {
          for (var n = 1; n < 2060; n++) CampaignStructure.levelId(n): 2,
        },
      ),
    );
    final started = player.startLevel(campaign, 2060, config, nowMs: 2000);
    final json = SaveCodec.encode((started as PlayerUpdated).state);
    // As written by a build before the correction: budget 31, 12 moves in.
    final active = Map<String, Object?>.of(
      json['active']! as Map<String, Object?>,
    );
    active['moveBudget'] = 31;
    active['movesUsed'] = 12;
    final old = Map<String, Object?>.of(json)..['active'] = active;

    final loaded = SaveCodec.decode(old, campaign);
    expect(loaded.discardedAttempt, isFalse);
    expect(loaded.state.active?.levelId, 'c2060');
    expect(loaded.state.active?.moveBudget, 31);
    expect(loaded.state.active?.movesUsed, 12);
    expect(loaded.state.progress.bestStars['c2059'], 2);
  });
}
