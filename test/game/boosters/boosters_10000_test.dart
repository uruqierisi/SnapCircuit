import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/boosters/booster_planner.dart';
import 'package:snap_circuit/game/levels/campaign_index.dart';
import 'package:snap_circuit/game/levels/campaign_segment.dart';
import 'package:snap_circuit/game/levels/campaign_structure.dart';
import 'package:snap_circuit/game/levels/levels.dart';
import 'package:snap_circuit/game/solver/solver.dart';
import 'package:snap_circuit/game/state/game_session.dart';
import 'package:snap_circuit/game/state/session_phase.dart';

import '../progression/player_fixtures.dart';

/// All five boosters on representative levels across the 10,000-level
/// campaign (Phase 16, owner brief §14 and §16).
void main() {
  const representative = [
    100,
    101,
    150,
    500,
    501,
    999,
    1000,
    2500,
    5000,
    7500,
    9999,
    10000,
  ];
  final index = CampaignIndex.decode(
    jsonDecode(File(CampaignIndex.assetPath).readAsStringSync()),
  );
  final v1 = Campaign.parse(
    File('assets/levels/campaign_v1.json').readAsStringSync(),
  );
  final segments = <int, CampaignSegment>{};
  LevelDefinition level(int n) {
    final s = CampaignStructure.segmentOf(n);
    if (s == 1) return v1.byNumber(n)!;
    final segment = segments[s] ??= CampaignSegment.parse(
      File(CampaignSegment.assetPath(s)).readAsStringSync(),
      segment: s,
    );
    return segment.levels[n - segment.first];
  }

  for (final n in representative) {
    // Every representative level the shipped index covers is tested; the
    // asset test separately requires the index to cover all 10,000.
    if (n > index.length) continue;
    test('level $n: hint, hammer, shuffle, undo and free turn', () {
      final def = level(n);
      expect(def.number, n);
      final puzzle = def.puzzle;

      // Hint target with the interactive budget, else the witness.
      final watch = Stopwatch()..start();
      final solved = CircuitSolver.solve(
        puzzle,
        limits: BoosterPlanner.interactiveLimits,
      );
      watch.stop();
      expect(solved.status, isNot(SolveStatus.unsolvable));
      final target = BoosterPlanner.targetFor(
        puzzle,
        witness: def.solution.board,
        solved: solved,
      );
      expect(target, isNotNull);
      final advice = BoosterPlanner.hint(puzzle, target!);
      expect(advice, isNotNull);
      expect(BoosterPlanner.hammerTargets(puzzle.board, target), isNotEmpty);

      final shuffle = BoosterPlanner.shuffle(
        puzzle,
        solution: target,
        movesLeft: def.moveBudget,
        seed: n,
      );
      expect(shuffle, isNotNull);
      expect(shuffle!.cost, lessThanOrEqualTo(def.moveBudget));

      final start = GameSession.start(
        levelId: def.id,
        attemptId: 'a',
        puzzle: puzzle,
        moveBudget: def.moveBudget,
        stars: def.stars,
      );
      final cell = firstRotatable(puzzle.board);
      final turned = accepted(start.rotate(cell));
      expect(accepted(turned.undo()).puzzle.board, puzzle.board);
      final armed = accepted(start.armFreeTurn());
      final free = accepted(armed.rotate(cell));
      expect(free.movesUsed, 0, reason: 'a free turn costs no move');

      // Solvable without any booster: the stored solution fits the budget.
      expect(def.solution.cost, lessThanOrEqualTo(def.moveBudget));
      expect(playWitness(start, def).phase, isA<Won>());
    });
  }
}
