import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';
import 'package:snap_circuit/game/generation/puzzle_signature.dart';
import 'package:snap_circuit/game/generation/seeded_random.dart';
import 'package:snap_circuit/game/levels/levels.dart';
import 'package:snap_circuit/game/solver/solver.dart';

import '../../../tool/campaign/campaign_builder.dart';
import '../../../tool/campaign/campaign_spec.dart';

/// Checks the shipped campaign file against the GDD §9 campaign table and
/// re-verifies every level from scratch (TEST_STRATEGY §3).
void main() {
  final campaign = Campaign.parse(
    File('assets/levels/campaign_v1.json').readAsStringSync(),
  );
  final levels = campaign.levels;

  test('has exactly 100 levels with stable ids', () {
    expect(campaign.id, campaignId);
    expect(campaign.version, campaignVersion);
    expect(levels, hasLength(100));
    for (final level in levels) {
      expect(level.id, 'c${level.number.toString().padLeft(3, '0')}');
    }
  });

  test('follows the campaign progression table', () {
    (int, Set<Difficulty>) expected(int n) => switch (n) {
      <= 5 => (3, {Difficulty.tutorial}),
      <= 10 => (3, {Difficulty.easy}),
      <= 20 => (4, {Difficulty.easy, Difficulty.medium}),
      <= 35 => (4, {Difficulty.medium}),
      <= 50 => (5, {Difficulty.medium, Difficulty.hard}),
      <= 60 => (5, {Difficulty.hard}),
      <= 70 => (6, {Difficulty.hard}),
      <= 90 => (6, {Difficulty.advanced}),
      _ => (7, {Difficulty.expert}),
    };
    for (final level in levels) {
      final (size, difficulties) = expected(level.number);
      expect(level.rows, size, reason: level.id);
      expect(level.cols, size, reason: level.id);
      expect(difficulties, contains(level.difficulty), reason: level.id);
      final receivers = level.metrics.receivers;
      if (level.number <= 5) expect(receivers, 1, reason: level.id);
      if (level.number <= 10) {
        expect(receivers, inInclusiveRange(1, 2), reason: level.id);
      }
    }
  });

  test('difficulty rises from band to band', () {
    const bands = [
      (1, 10),
      (11, 20),
      (21, 35),
      (36, 50),
      (51, 70),
      (71, 90),
      (91, 100),
    ];
    double average(int from, int to) =>
        levels
            .sublist(from - 1, to)
            .map((l) => l.metrics.score)
            .reduce((a, b) => a + b) /
        (to - from + 1);
    final averages = [for (final (from, to) in bands) average(from, to)];
    for (var i = 1; i < averages.length; i++) {
      expect(averages[i], greaterThan(averages[i - 1]), reason: 'band $i');
    }
  });

  test('mechanics appear where they are introduced', () {
    bool hasLock(LevelDefinition l) => l.metrics.lockedTiles > 0;
    bool hasCross(LevelDefinition l) =>
        l.puzzle.board.tiles.any((t) => t.type == TileType.cross);
    for (final level in levels) {
      if (level.number < 16) expect(hasLock(level), isFalse);
      if (level.number < 36) expect(hasCross(level), isFalse);
      if (level.number < 41) expect(level.metrics.channels, 1);
    }
    expect(hasLock(levels[15]), isTrue);
    final l36 = levels[35];
    final analysis = CircuitAnalyzer.analyze(
      l36.puzzle.withBoard(l36.solution.board),
    );
    expect(
      l36.solution.board.positions.any(
        (p) =>
            l36.solution.board.tileAt(p).type == TileType.cross &&
            analysis.isPowered(p),
      ),
      isTrue,
    );
    expect(levels[40].metrics.channels, 2);
    for (final MapEntry(key: number, value: key) in tutorialKeys.entries) {
      expect(levels[number - 1].tutorial, key);
    }
    expect(levels.where((l) => l.tutorial != null), hasLength(9));
  });

  test('every layout is distinct up to rotation and reflection', () {
    final signatures = {
      for (final l in levels) puzzleSignature(l.puzzle, l.solution.board),
    };
    expect(signatures, hasLength(levels.length));
  });

  test('a fresh solver run confirms every stored cost', () {
    for (final level in levels) {
      final result = CircuitSolver.solve(level.puzzle, limits: buildLimits);
      expect(result.hasSolution, isTrue, reason: level.id);
      final solution = result.solution!;
      expect(
        CircuitAnalyzer.analyze(level.puzzle.withBoard(solution)).isSolved,
        isTrue,
      );
      if (level.solution.costIsProvenMinimum) {
        expect(result.status, SolveStatus.optimal, reason: level.id);
        expect(result.cost, level.solution.cost, reason: level.id);
      } else {
        expect(result.cost, lessThanOrEqualTo(level.solution.cost));
      }
      expect(level.moveBudget, greaterThanOrEqualTo(result.cost!));
      expect(level.stars.three, greaterThanOrEqualTo(result.cost!));
    }
  });

  test('random player-modified states stay solvable', () {
    final random = SeededRandom(2026);
    for (final level in levels) {
      var board = level.puzzle.board;
      for (var t = 0; t < 1 + random.nextInt(12); t++) {
        final position = random.pick(board.positions.toList());
        if (board.rotate(position) case Rotated(board: final next)) {
          board = next;
        }
      }
      final played = level.puzzle.withBoard(board);
      final result = CircuitSolver.solve(played, limits: buildLimits);
      expect(result.status, isNot(SolveStatus.unsolvable), reason: level.id);
      if (result.hasSolution) {
        expect(
          CircuitAnalyzer.analyze(played.withBoard(result.solution!)).isSolved,
          isTrue,
        );
        expect(rotationCost(board, result.solution!), result.cost);
      }
    }
  });

  test('handcrafted levels rebuild identically', () {
    for (final spec in handcraftedLevels) {
      expect(
        LevelCodec.encode(buildHandcrafted(spec)),
        LevelCodec.encode(levels[spec.number - 1]),
        reason: 'level ${spec.number}',
      );
    }
  });

  test('sampled generated levels regenerate identically', () {
    for (final number in [11, 36, 41, 64]) {
      final taken = {
        for (final l in levels.take(number - 1))
          puzzleSignature(l.puzzle, l.solution.board),
      };
      expect(
        LevelCodec.encode(buildGenerated(number, taken)),
        LevelCodec.encode(levels[number - 1]),
        reason: 'level $number',
      );
    }
  });
}
