import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/features/gameplay/gameplay_screen.dart';
import 'package:snap_circuit/features/gameplay/player_controller.dart';
import 'package:snap_circuit/features/gameplay/widgets/board_view.dart';
import 'package:snap_circuit/features/gameplay/widgets/gameplay_hud.dart';
import 'package:snap_circuit/features/gameplay/widgets/result_panels.dart';
import 'package:snap_circuit/game/board/circuit_board_game.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/state/game_session.dart';
import 'package:snap_circuit/game/state/session_phase.dart';

import '../../game/board/board_fixtures.dart';
import '../../helpers/fake_settings_storage.dart';
import '../../helpers/pump_app.dart';
import '../../services/fake_save_store.dart';

CircuitBoardGame _game(WidgetTester tester) => tester
    .widget<GameWidget<CircuitBoardGame>>(find.byKey(BoardView.gameKey))
    .game!;

PlayerState _player(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(GameplayScreen)))
        .read(playerControllerProvider)
        .value!
        .player;

GameSession _active(WidgetTester tester) => _player(tester).active!;

/// A rotatable, unlocked cell of the active board.
GridPosition _spinnable(GameSession s) =>
    s.puzzle.board.positions.firstWhere((p) {
      final t = s.puzzle.board.tileAt(p);
      return !t.locked && t.type.period > 1;
    });

Future<void> _boot(WidgetTester tester, {FakeSaveStore? saves}) async {
  await tester.binding.setSurfaceSize(const Size(412, 915));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await pumpSnapCircuitApp(
    tester,
    storage: FakeSettingsStorage(),
    saves: saves,
  );
  await pumpFrames(tester);
}

void main() {
  testWidgets('boots into level 1 with the HUD and the board', (tester) async {
    await _boot(tester);
    final s = _active(tester);
    expect(s.levelId, level(1).id);
    expect(find.byKey(GameplayHud.movesKey), findsOneWidget);
    expect(_game(tester).tiles, hasLength(9));
    expect(find.bySemanticsLabel(RegExp('moves left')), findsWidgets);
  });

  testWidgets('a tap costs a move and the HUD follows', (tester) async {
    await _boot(tester);
    final budget = _active(tester).moveBudget;
    _game(tester).tapCell(_spinnable(_active(tester)));
    await pumpFrames(tester);
    expect(_active(tester).movesUsed, 1);
    expect(
      find.descendant(
        of: find.byKey(GameplayHud.movesKey),
        matching: find.text('${budget - 1}'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('winning on the final move settles once and shows victory', (
    tester,
  ) async {
    await _boot(tester);
    final coins = _player(tester).wallet.balance;
    for (final p in witnessTaps(_active(tester), 1)) {
      _game(tester).tapCell(p);
    }
    expect(_active(tester).phase, isA<Won>());
    await pumpFrames(tester, total: const Duration(seconds: 3));
    expect(find.byType(VictoryPanel), findsOneWidget);
    expect(_player(tester).active, isNull);
    expect(_player(tester).wallet.balance, greaterThan(coins));
    // The finished board stays on show behind the panel.
    expect(_game(tester).tiles, hasLength(9));

    await tester.tap(find.byKey(VictoryPanel.nextKey));
    await pumpFrames(tester, total: const Duration(seconds: 1));
    expect(find.byType(VictoryPanel), findsNothing);
    expect(_active(tester).levelId, level(2).id);
  });

  testWidgets('running out of moves offers a retry that costs a life', (
    tester,
  ) async {
    await _boot(tester);
    final s = _active(tester);
    final cell = _spinnable(s);
    for (var i = 0; i < s.moveBudget + 2; i++) {
      _game(tester).tapCell(cell);
    }
    await pumpFrames(tester);
    if (_active(tester).phase is Won) return; // spun into the solution
    expect(_active(tester).phase, isA<OutOfMoves>());
    expect(find.byType(OutOfMovesPanel), findsOneWidget);
    final lives = _player(tester).lives.count;

    await tester.tap(find.byKey(OutOfMovesPanel.retryKey));
    await pumpFrames(tester, total: const Duration(seconds: 1));
    expect(find.byType(OutOfMovesPanel), findsNothing);
    expect(_player(tester).lives.count, lives - 1);
    final retry = _active(tester);
    expect(retry.levelId, s.levelId);
    expect(retry.attemptId, isNot(s.attemptId));
    expect(retry.movesUsed, 0);
  });

  testWidgets('restart asks first after meaningful play', (tester) async {
    await _boot(tester);
    final first = _active(tester);
    _game(tester).tapCell(_spinnable(first));
    await pumpFrames(tester);

    await tester.tap(find.byKey(GameplayHud.restartKey));
    await pumpFrames(tester);
    await tester.tap(find.byKey(const Key('restart.cancel')));
    await pumpFrames(tester);
    expect(_active(tester).attemptId, first.attemptId);

    final lives = _player(tester).lives.count;
    await tester.tap(find.byKey(GameplayHud.restartKey));
    await pumpFrames(tester);
    await tester.tap(find.byKey(const Key('restart.confirm')));
    await pumpFrames(tester, total: const Duration(seconds: 1));
    expect(_active(tester).attemptId, isNot(first.attemptId));
    expect(_player(tester).lives.count, lives - 1);
  });

  testWidgets('losing every life shows the no-lives panel', (tester) async {
    await _boot(tester);
    final lives = _player(tester).lives.count;
    for (var i = 0; i < lives; i++) {
      _game(tester).tapCell(_spinnable(_active(tester)));
      await pumpFrames(tester);
      await tester.tap(find.byKey(GameplayHud.restartKey));
      await pumpFrames(tester);
      await tester.tap(find.byKey(const Key('restart.confirm')));
      await pumpFrames(tester, total: const Duration(seconds: 1));
    }
    expect(_player(tester).lives.count, 0);
    expect(find.byType(NoLivesPanel), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('an attempt in progress resumes after a relaunch', (
    tester,
  ) async {
    final saves = FakeSaveStore();
    await _boot(tester, saves: saves);
    final cell = _spinnable(_active(tester));
    _game(tester)
      ..tapCell(cell)
      ..tapCell(cell);
    await pumpFrames(tester);
    final before = _active(tester);

    await tester.pumpWidget(const SizedBox.shrink());
    await _boot(tester, saves: saves);
    final after = _active(tester);
    expect(after.attemptId, before.attemptId);
    expect(after.movesUsed, 2);
    expect(after.puzzle.board.tileAt(cell), before.puzzle.board.tileAt(cell));
    expect(
      _game(tester).tiles[cell]!.tile,
      before.puzzle.board.tileAt(cell),
      reason: 'the board shows the restored orientation',
    );
  });

  testWidgets('dark mode restyles the board', (tester) async {
    await _boot(tester);
    await tester.tap(find.byKey(GameplayHud.themeKey));
    await pumpFrames(tester);
    final context = tester.element(find.byType(GameplayScreen));
    expect(Theme.of(context).brightness, Brightness.dark);
    expect(_game(tester).tiles, hasLength(9));
  });
}
