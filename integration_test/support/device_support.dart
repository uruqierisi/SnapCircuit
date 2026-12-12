import 'dart:io';

import 'package:flame/game.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:snap_circuit/features/settings/theme_mode_controller.dart';
import 'package:snap_circuit/game/board/circuit_board_game.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/levels/campaign.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/progress_state.dart';
import 'package:snap_circuit/game/solver/solver.dart';
import 'package:snap_circuit/main.dart' as app;
import 'package:snap_circuit/services/content/campaign_loader.dart';
import 'package:snap_circuit/services/storage/save_repository.dart';
import 'package:snap_circuit/services/storage/save_store.dart';

import '../../test/helpers/pump_app.dart';

/// Shared on-device helpers. Everything runs through the real app entry
/// point (`main`), the real save file and the real Flame renderer.
abstract final class DeviceSupport {
  static Campaign? _campaign;

  static Future<Campaign> campaign() async =>
      _campaign ??= await CampaignLoader(PlatformAssetBundle()).load();

  /// Removes the save so the next launch is a first launch.
  static Future<void> clearSave() async {
    final dir = await getApplicationSupportDirectory();
    for (final name in ['save.json', 'save.json.bak', 'save.json.tmp']) {
      final f = File('${dir.path}/$name');
      if (f.existsSync()) f.deleteSync();
    }
  }

  /// Writes a save where every level is open and an attempt at [level] is
  /// in progress, so launching the app resumes straight into it.
  static Future<void> seedAttempt(int level, {int lives = 5}) async {
    final c = await campaign();
    final dir = await getApplicationSupportDirectory();
    const config = EconomyConfig.standard;
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    final base = PlayerState.initial(config, nowMs: now);
    final player = PlayerState(
      progress: ProgressState(
        unlockedLevel: c.levels.length,
        attemptCounter: 100,
      ),
      wallet: base.wallet,
      lives: base.lives,
    );
    final started = player.startLevel(c, level, config, nowMs: now);
    if (started is! PlayerUpdated) throw StateError('$started');
    await SaveRepository(
      FileSaveStore(dir),
      config,
      () => now,
    ).save(started.state);
  }

  /// Sets the stored theme before launch.
  static Future<void> setTheme(String mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(ThemeModeController.storageKey, mode);
  }

  /// Launches the real app and waits for the board.
  static Future<void> launch(WidgetTester tester) async {
    // Unmount any previous app so the save is read again.
    await tester.pumpWidget(const SizedBox.shrink());
    await app.main();
    await pumpFrames(tester, total: const Duration(milliseconds: 1500));
  }

  static Finder get gameFinder => find.byType(GameWidget<CircuitBoardGame>);

  static CircuitBoardGame game(WidgetTester tester) =>
      tester.widget<GameWidget<CircuitBoardGame>>(gameFinder).game!;

  /// Taps the centre of [cell] with a real pointer event.
  static Future<void> tapTile(WidgetTester tester, GridPosition cell) async {
    final layout = game(tester).layout!;
    final origin = tester.getTopLeft(gameFinder);
    await tester.tapAt(origin + layout.tileRect(cell).center);
  }

  /// The taps that turn the current board into the level's stored
  /// solution, revalidated against the live board, its locks and the
  /// moves left (WitnessPlanner).
  static Future<List<GridPosition>> witnessTaps(WidgetTester tester) async {
    final c = await campaign();
    final session = game(tester).session!;
    final level = c.byId(session.levelId)!;
    final plan = WitnessPlanner.plan(
      session.puzzle,
      level.solution.board,
      movesLeft: session.movesLeft,
    );
    if (plan is! PlanReady) throw StateError('no valid plan: $plan');
    return plan.taps;
  }
}
