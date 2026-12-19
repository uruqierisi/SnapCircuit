import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/features/gameplay/booster_solver.dart';
import 'package:snap_circuit/features/gameplay/sig_gameplay_screen.dart';
import 'package:snap_circuit/game/boosters/booster_planner.dart';
import 'package:snap_circuit/game/boosters/booster_type.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/solver/solver.dart';
import 'package:snap_circuit/game/state/history_entry.dart';
import 'package:snap_circuit/game/state/session_phase.dart';
import 'package:snap_circuit/shared/signature/booster_label.dart';
import 'package:snap_circuit/shared/signature/sig_failure.dart';
import 'package:snap_circuit/shared/signature/sig_moves_emblem.dart';
import 'package:snap_circuit/shared/signature/sig_moves_transfer.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/real_fonts.dart';
import '../../helpers/render_png.dart';
import '../../helpers/sig_app.dart';

void main() {
  setUpAll(loadRealFonts);
  const config = EconomyConfig.standard;

  // Hint and Hammer solve synchronously in tests (no isolate).
  final solver = boosterSolverProvider.overrideWithValue(
    (puzzle) async =>
        CircuitSolver.solve(puzzle, limits: BoosterPlanner.interactiveLimits),
  );

  Future<void> boot(WidgetTester tester, int level) async {
    await bootToGame(tester, saves: seededSaves(level), extra: [solver]);
    await pumpFrames(tester);
    expect(active(tester).levelId, bundledCampaign().byNumber(level)!.id);
  }

  Finder tool(BoosterType b) => find.bySemanticsLabel(RegExp('^${b.label}, '));

  Future<void> use(WidgetTester tester, BoosterType b) async {
    await tester.tap(tool(b));
    await pumpFrames(tester);
  }

  Board witness(WidgetTester tester) =>
      bundledCampaign().byId(active(tester).levelId)!.solution.board;

  testWidgets('on level 1 every booster is locked and consumes nothing', (
    tester,
  ) async {
    await bootToGame(tester, extra: [solver]);
    final before = player(tester);
    for (final b in BoosterType.values) {
      expect(
        find.bySemanticsLabel(RegExp('^${b.label}, locked until level ')),
        findsOneWidget,
      );
      await use(tester, b);
    }
    final after = player(tester);
    expect(after.wallet.balance, before.wallet.balance);
    expect(after.active?.movesUsed, before.active?.movesUsed);
    expect(after.active?.history, before.active?.history);
    expect(find.textContaining('UNLOCKS AT LEVEL'), findsOneWidget);
  });

  testWidgets('undo refunds the move from the free allowance', (tester) async {
    await boot(tester, 20);
    expect(find.bySemanticsLabel(RegExp('^Undo, 3 free')), findsOneWidget);
    await tapCell(tester, spinnable(active(tester)));
    await pumpFrames(tester);
    expect(active(tester).movesUsed, 1);
    await use(tester, BoosterType.undo);
    expect(active(tester).movesUsed, 0);
    expect(player(tester).wallet.balance, 200);
    expect(find.bySemanticsLabel(RegExp('^Undo, 2 free')), findsOneWidget);
    // Nothing left to undo: refused and explained, never charged.
    await use(tester, BoosterType.undo);
    expect(active(tester).undosUsed, 1);
    expect(find.text('NOTHING TO UNDO · NOTHING CHARGED'), findsOneWidget);
  });

  testWidgets('hint highlights a wrong tile, charges once, moves nothing', (
    tester,
  ) async {
    await boot(tester, 20);
    final board = active(tester).puzzle.board;
    // A double tap while the solver runs is one hint.
    await tester.tap(tool(BoosterType.hint));
    await tester.tap(tool(BoosterType.hint), warnIfMissed: false);
    await pumpFrames(tester);
    expect(
      player(tester).wallet.balance,
      200 - config.boosterCost(BoosterType.hint),
    );
    expect(active(tester).puzzle.board, board);
    final guide = sigGame(tester).guide;
    expect(guide, isNotNull);
    expect(
      board.tileAt(guide!).ports,
      isNot(witness(tester).tileAt(guide).ports),
      reason: 'the highlighted tile really is wrong (witness view)',
    );
    expect(find.textContaining('HINT · TURN THE GLOWING TILE'), findsOneWidget);
  });

  testWidgets('hammer: a right tile is refused free, a wrong one snaps', (
    tester,
  ) async {
    await boot(tester, 30);
    await use(tester, BoosterType.hammer);
    expect(find.bySemanticsLabel(RegExp('^Hammer, selected')), findsOneWidget);
    final s = active(tester);
    final solved = CircuitSolver.solve(
      s.puzzle,
      limits: BoosterPlanner.interactiveLimits,
    );
    final target = BoosterPlanner.targetFor(
      s.puzzle,
      witness: witness(tester),
      solved: solved,
    )!;
    final targets = BoosterPlanner.hammerTargets(s.puzzle.board, target);
    final right = s.puzzle.board.positions.firstWhere(
      (p) =>
          s.puzzle.board.tileAt(p).rotatesMeaningfully &&
          !targets.containsKey(p),
    );
    await tapCell(tester, right);
    await pumpFrames(tester);
    expect(player(tester).wallet.balance, 200);
    expect(active(tester).puzzle.board, s.puzzle.board);
    final wrong = targets.keys.first;
    await tapCell(tester, wrong);
    await pumpFrames(tester);
    expect(
      player(tester).wallet.balance,
      200 - config.boosterCost(BoosterType.hammer),
    );
    expect(active(tester).puzzle.board.tileAt(wrong), targets[wrong]);
    expect(active(tester).movesUsed, 0);
    expect(active(tester).history.last, isA<HistoryBarrier>());
  });

  testWidgets('free turn: the next turn costs no move and 25 coins', (
    tester,
  ) async {
    await boot(tester, 20);
    await use(tester, BoosterType.freeTurn);
    expect(active(tester).freeTurnArmed, isTrue);
    expect(player(tester).wallet.balance, 200, reason: 'arming is free');
    await tapCell(tester, spinnable(active(tester)));
    await pumpFrames(tester);
    expect(active(tester).movesUsed, 0);
    expect(active(tester).freeTurnArmed, isFalse);
    expect(
      player(tester).wallet.balance,
      200 - config.boosterCost(BoosterType.freeTurn),
    );
  });

  testWidgets('shuffle re-orients for free once, keeping the moves', (
    tester,
  ) async {
    await boot(tester, 40);
    await tapCell(tester, spinnable(active(tester)));
    await pumpFrames(tester);
    final before = active(tester);
    await use(tester, BoosterType.shuffle);
    final after = active(tester);
    expect(after.puzzle.board, isNot(before.puzzle.board));
    expect(after.movesUsed, before.movesUsed);
    expect(after.shufflesUsed, 1);
    expect(player(tester).wallet.balance, 200);
    expect(
      find.bySemanticsLabel(
        RegExp('^Shuffle, ${config.boosterCost(BoosterType.shuffle)} coins'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('out of moves: +5 moves continues the same attempt once', (
    tester,
  ) async {
    await boot(tester, 20);
    final attempt = active(tester).attemptId;
    final cell = spinnable(active(tester));
    while (active(tester).phase is Playing) {
      await tapCell(tester, cell);
      await pumpFrames(tester);
    }
    if (active(tester).phase is! OutOfMoves) return; // solved by chance
    await pumpUntil(tester, find.byType(SigFailure));
    await pumpFrames(tester, total: const Duration(seconds: 1));
    final label = '+${config.extraMovesCount} MOVES';
    await tester.tap(find.text(label));
    await tester.tap(find.text(label), warnIfMissed: false);
    // Phase 18C Part 2: energy flies to the counter, which shows +5.
    await pumpFrames(tester, total: const Duration(milliseconds: 380));
    await captureScreen(
      tester,
      find.byType(SigGameplayScreen),
      '05_failure/moves_transfer_bolt',
    );
    await pumpFrames(tester, total: const Duration(milliseconds: 320));
    await captureScreen(
      tester,
      find.byType(SigGameplayScreen),
      '05_failure/moves_transfer_counter',
    );
    expect(find.byType(SigMovesTransfer), findsOneWidget);
    final emblem = tester.widget<SigMovesEmblem>(find.byType(SigMovesEmblem));
    expect((emblem.gained, emblem.charge > 0), (config.extraMovesCount, true));
    await pumpFrames(tester, total: const Duration(seconds: 1));
    expect(find.byType(SigMovesTransfer), findsNothing);
    expect(active(tester).attemptId, attempt);
    expect(active(tester).phase, isA<Playing>());
    expect(active(tester).movesLeft, config.extraMovesCount);
    expect(player(tester).wallet.balance, 200 - config.extraMovesCost);
    expect(player(tester).lives.count, 5, reason: 'no life was spent');
    expect(find.byType(SigGameplayScreen), findsOneWidget);
  });
}
