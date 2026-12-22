import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/shell/hub_tab.dart';
import 'package:snap_circuit/features/menu/sig_home_screen.dart';
import 'package:snap_circuit/features/purchases/purchase_providers.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/economy/wallet.dart';
import 'package:snap_circuit/game/levels/campaign_structure.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/progress_state.dart';
import 'package:snap_circuit/services/audio/music_player.dart';
import 'package:snap_circuit/services/audio/sig_voice.dart';
import 'package:snap_circuit/services/content/campaign_loader.dart';
import 'package:snap_circuit/services/purchases/dev_purchase_service.dart';

import 'prod_support.dart';

/// Shared steps for the Phase 18 hardware recording scenes: live frames
/// (no screenshots), human pacing, the real music loop and the isolated
/// profile (D-057).
const String _themeDefine = String.fromEnvironment(
  'THEME',
  defaultValue: 'light',
);

String? _themeOverride;

/// The scene theme: `--dart-define=THEME`, or the host's `qa_scene.txt`.
String get sceneTheme => _themeOverride ?? _themeDefine;

/// Phase 18 emulator QA: one prebuilt test APK runs any scene. The host
/// sets `debug.snapqa.scene` to `<scene>:<theme>` before each run (a
/// shell-written file in the app folder is unreadable on Android 17);
/// without it, [fallback] and the defines are used.
Future<String> qaSceneChoice(String fallback) async {
  final ProcessResult result;
  try {
    result = await Process.run('getprop', ['debug.snapqa.scene']);
  } on ProcessException {
    return fallback;
  }
  final value = '${result.stdout}'.trim();
  if (value.isEmpty) return fallback;
  final parts = value.split(':');
  if (parts.length > 1) _themeOverride = parts[1];
  return parts.first;
}

void step(String name) => debugPrint('SCENE $name');

Future<void> pause(WidgetTester tester, [int ms = 1200]) =>
    run(tester, Duration(milliseconds: ms));

/// A player at [level] with 1–3 stars on every earlier level.
PlayerState seededAt(int level, {int coins = 1500}) {
  final base = PlayerState.initial(
    EconomyConfig.standard,
    nowMs: DateTime.now().toUtc().millisecondsSinceEpoch,
  );
  return base.copyWith(
    progress: ProgressState(
      unlockedLevel: level,
      bestStars: {
        for (var n = 1; n < level; n++) CampaignStructure.levelId(n): 1 + n % 3,
      },
    ),
    wallet: Wallet(balance: coins),
  );
}

/// Launches [profile] in [sceneTheme] with music and the test store, and
/// waits for Home.
Future<void> launchScene(
  WidgetTester tester,
  ProdProfile profile, {
  bool sound = true,
  MusicPlayer? music,
  SigVoiceLoader? voices,
  List<Override> extra = const [],
}) async {
  await profile.prefs.setString('settings.theme_mode', sceneTheme);
  // Preferences are stored as strings (SettingsStorage).
  await profile.prefs.setString('settings.sound', '$sound');
  step('launch');
  await profile.launch(
    tester,
    voices: voices,
    extra: [
      musicPlayerProvider.overrideWithValue(music ?? LayeredMusic()),
      purchaseServiceProvider.overrideWithValue(
        DevPurchaseService(
          (_) async => DevPurchaseChoice.cancel,
          nonConsumables: const {'remove_ads'},
          now: () => DateTime.now().millisecondsSinceEpoch,
        ),
      ),
      acceptSandboxProvider.overrideWithValue(true),
      ...extra,
    ],
  );
  await until(
    tester,
    find.byType(SigHomeScreen),
    limit: const Duration(seconds: 15),
  );
  await pause(tester, 1500);
}

Future<void> selectTab(
  WidgetTester tester,
  SigHubTab t, [
  int ms = 2000,
]) async {
  containerOf(tester).read(hubTabProvider.notifier).select(t);
  await pause(tester, ms);
}

/// Taps PLAY on Home and waits for the board.
Future<void> playFromHome(WidgetTester tester) async {
  await tester.tap(find.textContaining('PLAY  ·  LEVEL'));
  await until(tester, boardFinder(), limit: const Duration(seconds: 10));
  await pause(tester, 1500);
}

/// Solves the current level through real taps, [gapMs] apart.
Future<void> solveLevel(WidgetTester tester, {int gapMs = 420}) async {
  final campaign = containerOf(tester).read(campaignProvider).value!;
  for (final cell in solutionTaps(campaign, playerOf(tester).active!)) {
    await tapCell(tester, cell);
    await pause(tester, gapMs);
  }
}

/// Spends every move on a tile the solution never turns: an honest loss.
Future<void> runOutOfMoves(WidgetTester tester) async {
  final campaign = containerOf(tester).read(campaignProvider).value!;
  final session = playerOf(tester).active!;
  final idle = idleCell(campaign, session);
  for (var i = session.movesUsed; i < session.moveBudget; i++) {
    await tapCell(tester, idle);
    await pause(tester, 240);
  }
}

/// Celebration actions; Phase 18D numbers them ("ENTER SECTOR 3").
final RegExp _celebrationExits = RegExp(
  r'^(CONTINUE|ENTER SECTOR( \d+)?|ENTER WORLD( \d+)?|GREAT)$',
);

/// Lets any milestone celebration play, then dismisses it, until [target]
/// shows with no celebration over it for a moment, or [limitMs] passes.
Future<void> waitThroughCelebrations(
  WidgetTester tester,
  Finder target, {
  int limitMs = 30000,
  int watchMs = 3500,
}) async {
  var clear = 0;
  for (var t = 0; t < limitMs; t += 200) {
    final found = find.textContaining(_celebrationExits);
    final exit = found.evaluate().isEmpty ? null : found;
    if (exit != null) {
      clear = 0;
      await pause(tester, watchMs);
      await tester.tap(exit.first);
    } else if (target.evaluate().isNotEmpty) {
      clear += 200;
      if (clear >= 1200) return;
    }
    await pause(tester, 200);
  }
  throw TestFailure('timed out waiting for $target');
}

/// [waitThroughCelebrations] that also reports what it dismissed, in
/// order (Phase 18F.1 §15.4 popup sequencing).
Future<List<String>> celebrationsUntil(
  WidgetTester tester,
  Finder target, {
  int limitMs = 30000,
  int watchMs = 3000,
}) async {
  final seen = <String>[];
  var clear = 0;
  for (var t = 0; t < limitMs; t += 200) {
    final found = find.textContaining(_celebrationExits);
    if (found.evaluate().isNotEmpty) {
      clear = 0;
      final label = (found.evaluate().first.widget as Text).data ?? '?';
      await pause(tester, watchMs);
      seen.add(label);
      await tester.tap(found.first);
    } else if (target.evaluate().isNotEmpty) {
      clear += 200;
      if (clear >= 1200) return seen;
    }
    await pause(tester, 200);
  }
  throw TestFailure('timed out waiting for $target (dismissed $seen)');
}
