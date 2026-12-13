import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/features/gameplay/sig_gameplay_screen.dart';
import 'package:snap_circuit/game/state/session_phase.dart';
import 'package:snap_circuit/shared/signature/sig_failure.dart';
import 'package:snap_circuit/shared/signature/sig_hud.dart';
import 'package:snap_circuit/shared/signature/sig_panels.dart';
import 'package:snap_circuit/shared/signature/sig_victory.dart';

import '../../game/board/board_fixtures.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/real_fonts.dart';
import '../../helpers/sig_app.dart';
import '../../services/fake_save_store.dart';

/// Solves the active level through the real gesture layer.
Future<void> _solve(WidgetTester tester, int number) async {
  for (final p in witnessTaps(active(tester), number)) {
    await tapCell(tester, p);
  }
}

/// Spends every move on a tile the solution never turns (never a win).
Future<void> _exhaust(WidgetTester tester) async {
  final s = active(tester);
  final cell = spinnable(s, avoid: witnessTaps(s, 1).toSet());
  for (var i = 0; i < s.moveBudget; i++) {
    await tapCell(tester, cell);
  }
}

Future<void> _pause(WidgetTester tester) async {
  await tester.tap(find.bySemanticsLabel('Pause'));
  await pumpFrames(tester);
}

void main() {
  setUpAll(loadRealFonts);

  testWidgets('PLAY opens level 1 in the Signature design', (tester) async {
    await bootToGame(tester);
    expect(find.byType(SigGameplayScreen), findsOneWidget);
    expect(active(tester).levelId, level(1).id);
    expect(find.byType(SigHud), findsOneWidget);
    expect(find.bySemanticsLabel('Level 1'), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp('^${level(1).moveBudget} moves left')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('a tap rotates, costs one move and the HUD follows', (
    tester,
  ) async {
    await bootToGame(tester);
    final s = active(tester);
    final cell = spinnable(s);
    await tapCell(tester, cell);
    await pumpFrames(tester);
    final after = active(tester);
    expect(after.movesUsed, 1);
    expect(after.puzzle.board.tileAt(cell), isNot(s.puzzle.board.tileAt(cell)));
    expect(
      sigGame(tester).scene.puzzle.board.tileAt(cell),
      after.puzzle.board.tileAt(cell),
    );
    expect(
      find.bySemanticsLabel(RegExp('^${s.moveBudget - 1} moves left')),
      findsOneWidget,
    );
  });

  testWidgets('rapid taps count once each and the board stays in sync', (
    tester,
  ) async {
    await bootToGame(tester);
    final cell = spinnable(active(tester));
    for (var i = 0; i < 3; i++) {
      await tapCell(tester, cell);
    }
    expect(active(tester).movesUsed, 3, reason: 'same frame, three moves');
    await pumpFrames(tester);
    expect(
      sigGame(tester).scene.puzzle.board,
      active(tester).puzzle.board,
      reason: 'the drawing lands on the engine state',
    );
    expect(sigGame(tester).still, isTrue);
  });

  testWidgets('a locked tile refuses without spending a move', (tester) async {
    final number = [for (var n = 1; n <= 100; n++) n].firstWhere(
      (n) =>
          level(n).puzzle.board.positions
              .any((p) => level(n).puzzle.board.tileAt(p).locked),
    );
    await bootToGame(tester, saves: seededSaves(number));
    final s = active(tester);
    expect(s.levelId, level(number).id);
    final locked = s.puzzle.board.positions.firstWhere(
      (p) => s.puzzle.board.tileAt(p).locked,
    );
    await tapCell(tester, locked);
    await pumpFrames(tester);
    expect(active(tester).movesUsed, 0);
    expect(active(tester).puzzle.board, s.puzzle.board);
  });

  testWidgets('winning settles once, shows real values, NEXT opens level 2', (
    tester,
  ) async {
    await bootToGame(tester);
    final coins = player(tester).wallet.balance;
    await _solve(tester, 1);
    // Settling starts at once; the save never waits for the animation.
    final pending = player(tester).active;
    expect(pending == null || pending.phase is Won, isTrue);
    await pumpUntil(tester, find.byType(SigVictory));
    await pumpFrames(tester, total: const Duration(seconds: 3));
    expect(find.byType(SigVictory), findsOneWidget);
    expect(player(tester).active, isNull, reason: 'settled before the panel');
    final earned = player(tester).wallet.balance - coins;
    expect(earned, greaterThan(0));
    final victory = tester.widget<SigVictory>(find.byType(SigVictory));
    expect(victory.reward, earned);
    expect(victory.level, 1);
    expect(victory.stars, player(tester).progress.starsFor(level(1).id));
    expect(player(tester).progress.unlockedLevel, 2);

    await tester.tap(find.text('NEXT LEVEL'));
    await pumpFrames(tester, total: const Duration(seconds: 1));
    expect(find.byType(SigVictory), findsNothing);
    expect(active(tester).levelId, level(2).id);
    expect(player(tester).wallet.balance, coins + earned, reason: 'once');
  });

  testWidgets('replay after a win starts a fresh attempt with no new reward', (
    tester,
  ) async {
    await bootToGame(tester);
    await _solve(tester, 1);
    await pumpUntil(tester, find.byType(SigVictory));
    await pumpFrames(tester, total: const Duration(seconds: 3));
    final balance = player(tester).wallet.balance;
    await tester.tap(find.bySemanticsLabel('Replay'));
    await pumpFrames(tester, total: const Duration(seconds: 1));
    expect(active(tester).levelId, level(1).id);
    expect(active(tester).movesUsed, 0);
    expect(player(tester).wallet.balance, balance);
  });

  testWidgets('out of moves costs no life; retry costs exactly one', (
    tester,
  ) async {
    await bootToGame(tester);
    final first = active(tester);
    final lives = player(tester).lives.count;
    await _exhaust(tester);
    await pumpUntil(tester, find.byType(SigFailure));
    await pumpFrames(tester);
    expect(active(tester).phase, isA<OutOfMoves>());
    expect(player(tester).lives.count, lives, reason: 'the panel is free');
    expect(find.textContaining('Retry uses 1 life'), findsOneWidget);

    await tester.tap(find.text('RETRY'));
    await pumpFrames(tester, total: const Duration(milliseconds: 300));
    expect(player(tester).lives.count, lives - 1);
    await pumpFrames(tester, total: const Duration(seconds: 2));
    expect(find.byType(SigFailure), findsNothing);
    final retry = active(tester);
    expect(retry.levelId, first.levelId);
    expect(retry.attemptId, isNot(first.attemptId));
    expect(retry.movesUsed, 0);
    expect(player(tester).lives.count, lives - 1, reason: 'only once');
  });

  testWidgets('restart is free before a move and costs a life after one', (
    tester,
  ) async {
    await bootToGame(tester);
    final lives = player(tester).lives.count;
    final first = active(tester);
    await _pause(tester);
    expect(find.text('Restarting or leaving now is free'), findsOneWidget);
    await tester.tap(find.text('RESTART'));
    await pumpFrames(tester, total: const Duration(seconds: 1));
    expect(active(tester).attemptId, isNot(first.attemptId));
    expect(player(tester).lives.count, lives);

    await tapCell(tester, spinnable(active(tester)));
    await pumpFrames(tester);
    await _pause(tester);
    expect(find.text('Restarting or leaving now uses 1 life'), findsOneWidget);
    await tester.tap(find.text('RESUME'));
    await pumpFrames(tester);
    expect(find.byType(SigPause), findsNothing);
    expect(player(tester).lives.count, lives);

    await _pause(tester);
    await tester.tap(find.text('RESTART'));
    await pumpFrames(tester, total: const Duration(seconds: 1));
    expect(player(tester).lives.count, lives - 1);
    expect(active(tester).movesUsed, 0);
  });

  testWidgets('MENU leaves the attempt and returns to the main menu', (
    tester,
  ) async {
    await bootToGame(tester);
    await tapCell(tester, spinnable(active(tester)));
    await pumpFrames(tester);
    final lives = player(tester).lives.count;
    await _pause(tester);
    await tester.tap(find.text('MENU'));
    await pumpFrames(tester, total: const Duration(seconds: 1));
    expect(find.byType(SigGameplayScreen), findsNothing);
    expect(find.textContaining('PLAY  ·  LEVEL 1'), findsOneWidget);
    expect(player(tester).active, isNull);
    expect(player(tester).lives.count, lives - 1);
  });

  testWidgets('losing every life shows out of lives with a countdown', (
    tester,
  ) async {
    await bootToGame(tester);
    final lives = player(tester).lives.count;
    for (var i = 0; i < lives; i++) {
      await tapCell(tester, spinnable(active(tester)));
      await pumpFrames(tester);
      await _pause(tester);
      await tester.tap(find.text('RESTART'));
      await pumpFrames(tester, total: const Duration(seconds: 1));
    }
    expect(player(tester).lives.count, 0);
    expect(find.byType(SigOutOfLives), findsOneWidget);
    expect(find.text('OUT OF LIVES'), findsOneWidget);
    expect(find.text('03:00'), findsOneWidget);
    expect(find.text('PLAY'), findsNothing, reason: 'no life to play with');

    expect(
      find.text('One life every 3 minutes, even while the game is closed.'),
      findsOneWidget,
    );
    testNowMs += const Duration(minutes: 3).inMilliseconds;
    await pumpFrames(tester);
    expect(find.text('LIFE RESTORED'), findsOneWidget);
    await tester.tap(find.text('PLAY'));
    await pumpFrames(tester, total: const Duration(seconds: 1));
    expect(find.byType(SigOutOfLives), findsNothing);
    expect(active(tester).movesUsed, 0);
  });

  testWidgets('an attempt in progress resumes after a relaunch', (
    tester,
  ) async {
    final saves = FakeSaveStore();
    await bootToGame(tester, saves: saves);
    final cell = spinnable(active(tester));
    await tapCell(tester, cell);
    await tapCell(tester, cell);
    await pumpFrames(tester);
    final before = active(tester);

    await tester.pumpWidget(const SizedBox.shrink());
    await bootToGame(tester, saves: saves);
    final after = active(tester);
    expect(after.attemptId, before.attemptId);
    expect(after.movesUsed, 2);
    expect(
      sigGame(tester).scene.puzzle.board.tileAt(cell),
      before.puzzle.board.tileAt(cell),
      reason: 'the board shows the restored orientation',
    );
  });

  testWidgets('the coin display waits for the flight, then shows the '
      'saved balance once', (tester) async {
    await bootToGame(tester);
    final before = player(tester).wallet.balance;
    await _solve(tester, 1);
    await pumpUntil(tester, find.byType(SigVictory));
    final after = player(tester).wallet.balance;
    expect(after, greaterThan(before), reason: 'saved before any animation');
    expect(find.bySemanticsLabel('$before coins'), findsOneWidget);
    await pumpFrames(tester, total: const Duration(seconds: 3));
    expect(find.bySemanticsLabel('$after coins'), findsOneWidget);
    expect(player(tester).wallet.balance, after, reason: 'never re-granted');
  });

  testWidgets('tapping during the victory sequence skips it, once', (
    tester,
  ) async {
    await bootToGame(tester);
    await _solve(tester, 1);
    await pumpUntil(tester, find.byType(SigVictory));
    await tester.pump(const Duration(milliseconds: 50));
    expect(tester.widget<SigVictory>(find.byType(SigVictory)).t, lessThan(1));
    final saved = player(tester).wallet.balance;
    await tester.tapAt(const Offset(206, 200));
    await tester.pump(const Duration(milliseconds: 16));
    expect(tester.widget<SigVictory>(find.byType(SigVictory)).t, 1);
    expect(find.bySemanticsLabel('$saved coins'), findsOneWidget);
    await pumpFrames(tester, total: const Duration(seconds: 3));
    expect(player(tester).wallet.balance, saved);
  });

  testWidgets('the tutorial guide and caption show until the first move', (
    tester,
  ) async {
    await bootToGame(tester);
    final game = sigGame(tester);
    expect(game.guide, isNotNull);
    expect(witnessTaps(active(tester), 1), contains(game.guide));
    expect(find.text('TAP A TILE TO ROTATE IT'), findsOneWidget);
    await tapCell(tester, game.guide!);
    await pumpFrames(tester);
    expect(game.guide, isNull);
    expect(find.text('TAP A TILE TO ROTATE IT'), findsNothing);
  });

  testWidgets('after a win, pause stays reachable and MENU goes home', (
    tester,
  ) async {
    await bootToGame(tester);
    await _solve(tester, 1);
    await pumpUntil(tester, find.byType(SigVictory));
    await pumpFrames(tester, total: const Duration(seconds: 3));
    final coins = player(tester).wallet.balance;
    await _pause(tester);
    expect(find.byType(SigPause), findsOneWidget);
    await tester.tap(find.text('MENU'));
    await pumpFrames(tester, total: const Duration(seconds: 1));
    expect(find.byType(SigGameplayScreen), findsNothing);
    expect(find.textContaining('PLAY  ·  LEVEL 2'), findsOneWidget);
    expect(player(tester).wallet.balance, coins, reason: 'nothing re-settled');
  });

  testWidgets('out of moves: pause stays reachable over the panel', (
    tester,
  ) async {
    await bootToGame(tester);
    await _exhaust(tester);
    await pumpUntil(tester, find.byType(SigFailure));
    await pumpFrames(tester);
    await _pause(tester);
    expect(find.byType(SigPause), findsOneWidget);
    expect(find.text('Restarting or leaving now uses 1 life'), findsOneWidget);
  });
}
