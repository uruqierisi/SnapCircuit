import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/features/gameplay/player_controller.dart';
import 'package:snap_circuit/features/gameplay/sig_gameplay_screen.dart';
import 'package:snap_circuit/game/board/sig_board_game.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/levels/campaign.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/progress_state.dart';
import 'package:snap_circuit/game/save/save_codec.dart';
import 'package:snap_circuit/game/state/game_session.dart';

import '../services/fake_save_store.dart';
import 'fake_settings_storage.dart';
import 'pump_app.dart';

/// Boots the production app past the splash to the main menu.
Future<void> bootToMenu(
  WidgetTester tester, {
  FakeSettingsStorage? storage,
  FakeSaveStore? saves,
  Size size = const Size(412, 915),
  List<Override> extra = const [],
  bool celebrateSeeded = false,
  Campaign? campaign,
}) async {
  // The window and the surface agree, so MediaQuery reports the phone's
  // size (Phase 18 QA: a 800 × 600 MediaQuery over a tall surface made
  // the victory lift shrink the board in host renders).
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await pumpSnapCircuitApp(
    tester,
    storage: storage ?? FakeSettingsStorage(),
    saves: saves,
    extra: extra,
    celebrateSeeded: celebrateSeeded,
    campaign: campaign,
  );
  await pumpFrames(tester, total: const Duration(milliseconds: 2600));
}

/// Taps the menu's PLAY and lets the level open.
Future<void> tapPlay(WidgetTester tester) async {
  await tester.tap(find.textContaining('PLAY  ·  LEVEL'));
  await pumpFrames(tester, total: const Duration(seconds: 1));
}

/// Boots to the menu and opens the PLAY level.
Future<void> bootToGame(
  WidgetTester tester, {
  FakeSettingsStorage? storage,
  FakeSaveStore? saves,
  Size size = const Size(412, 915),
  List<Override> extra = const [],
  Campaign? campaign,
}) async {
  await bootToMenu(
    tester,
    storage: storage,
    saves: saves,
    size: size,
    extra: extra,
    campaign: campaign,
  );
  await tapPlay(tester);
}

ProviderContainer container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(MaterialApp)));

PlayerState player(WidgetTester tester) =>
    container(tester).read(playerControllerProvider).value!.player;

GameSession active(WidgetTester tester) => player(tester).active!;

Finder gameFinder() => find.descendant(
  of: find.byType(SigGameplayScreen),
  matching: find.byWidgetPredicate((w) => w is GameWidget),
);

SigBoardGame sigGame(WidgetTester tester) =>
    tester.widget<GameWidget<SigBoardGame>>(gameFinder()).game!;

/// Taps [cell] on screen, through the real gesture layer.
Future<void> tapCell(WidgetTester tester, GridPosition cell) async {
  final origin = tester.getTopLeft(gameFinder());
  final centre = sigGame(tester).layout.tileRect(cell).center;
  await tester.tapAt(origin + centre);
}

/// A rotatable, unlocked cell of [s].
GridPosition spinnable(GameSession s, {Set<GridPosition> avoid = const {}}) =>
    s.puzzle.board.positions.firstWhere((p) {
      final t = s.puzzle.board.tileAt(p);
      return !t.locked && t.type.period > 1 && !avoid.contains(p);
    });

/// Pumps until [finder] shows, up to [limit].
Future<void> pumpUntil(
  WidgetTester tester,
  Finder finder, {
  Duration limit = const Duration(seconds: 4),
}) async {
  const step = Duration(milliseconds: 50);
  for (var t = Duration.zero; t < limit; t += step) {
    if (finder.evaluate().isNotEmpty) return;
    await tester.pump(step);
  }
}

/// A save in which levels up to [unlockedLevel] are open, with
/// [bestStars] (level id → stars) already earned.
FakeSaveStore seededSaves(
  int unlockedLevel, {
  Map<String, int> bestStars = const {},
  GameSession? active,
}) {
  final fresh = PlayerState.initial(EconomyConfig.standard, nowMs: testNowMs);
  final state = PlayerState(
    progress: ProgressState(unlockedLevel: unlockedLevel, bestStars: bestStars),
    wallet: fresh.wallet,
    lives: fresh.lives,
    active: active,
  );
  return FakeSaveStore()..primary = SaveCodec.encodeText(state);
}
