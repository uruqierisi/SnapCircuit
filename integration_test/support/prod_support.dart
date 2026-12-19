import 'dart:async';

import 'dart:io';

import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:snap_circuit/app/app.dart';
import 'package:snap_circuit/features/gameplay/player_controller.dart';
import 'package:snap_circuit/features/gameplay/sig_gameplay_screen.dart';
import 'package:snap_circuit/features/settings/feedback_provider.dart';
import 'package:snap_circuit/game/board/sig_board_game.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/events/event_config.dart';
import 'package:snap_circuit/game/levels/campaign.dart';
import 'package:snap_circuit/game/progression/player_celebrations.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/state/game_session.dart';
import 'package:snap_circuit/services/audio/sig_feedback.dart';
import 'package:snap_circuit/services/audio/sig_voice.dart';
import 'package:snap_circuit/services/content/campaign_loader.dart';
import 'package:snap_circuit/services/storage/save_repository.dart';
import 'package:snap_circuit/services/storage/save_store.dart';
import 'package:snap_circuit/services/storage/settings_storage.dart';

/// The production app on a device with an isolated profile: the save
/// lives in its own folder and preferences use their own key prefix, so
/// evidence runs never read or change a real player's data.
final class ProdProfile {
  ProdProfile._(this.dir, this.prefs, this.campaign);

  final Directory dir;
  final SharedPreferences prefs;
  final Campaign campaign;

  static bool _prefixed = false;

  /// A fresh, empty profile named [name].
  static Future<ProdProfile> fresh(String name) async {
    if (!_prefixed) {
      // Evidence keys never mix with the app's own preferences. The
      // prefix can only be set once per process, before first use.
      SharedPreferences.setPrefix('it_phase5_5.');
      _prefixed = true;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    final support = await getApplicationSupportDirectory();
    final dir = Directory('${support.path}/it_$name');
    if (dir.existsSync()) dir.deleteSync(recursive: true);
    dir.createSync(recursive: true);
    final campaign = await CampaignLoader(rootBundle).load();
    return ProdProfile._(dir, prefs, campaign);
  }

  /// The profile [name] as an earlier process left it: nothing is
  /// cleared (Phase 18 emulator QA, persistence after a force-stop).
  static Future<ProdProfile> reopen(String name) async {
    if (!_prefixed) {
      SharedPreferences.setPrefix('it_phase5_5.');
      _prefixed = true;
    }
    final prefs = await SharedPreferences.getInstance();
    final support = await getApplicationSupportDirectory();
    final dir = Directory('${support.path}/it_$name');
    if (!dir.existsSync()) throw StateError('no profile $name to reopen');
    final campaign = await CampaignLoader(rootBundle).load();
    return ProdProfile._(dir, prefs, campaign);
  }

  /// Releases the audio players but keeps the save, for a later [reopen].
  Future<void> release() async {
    for (final live in List.of(_outputs)) {
      await live.dispose();
    }
    _outputs.clear();
  }

  final List<SigFeedbackLive> _outputs = [];

  /// Releases the audio players and deletes the profile's save folder.
  Future<void> dispose() async {
    for (final live in List.of(_outputs)) {
      await live.dispose();
    }
    _outputs.clear();
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  }

  SaveRepository get saves => SaveRepository(
    FileSaveStore(dir),
    EconomyConfig.standard,
    () => DateTime.now().toUtc().millisecondsSinceEpoch,
  );

  /// Writes [state] as the profile's save (a seeded starting point).
  Future<void> seed(PlayerState state) => saves.save(state);

  /// Seeds [state] as a player who already saw every milestone it has
  /// reached (Phase 11.5): no celebration backlog covers the screen.
  /// Tests of the celebrations themselves use [seed].
  Future<void> seedSeen(PlayerState state) => seed(
    state.markCelebrated(
      state.pendingCelebrations(campaign, EventConfig.standard),
    ),
  );

  /// One live output per launch, as `main.dart` creates per process.
  SigFeedbackLive _live(SigVoiceLoader? voices) {
    final live = SigFeedbackLive(voices: voices);
    _outputs.add(live);
    unawaited(live.warmUp());
    return live;
  }

  /// Launches the production app as `main.dart` does, on this profile.
  Future<void> launch(
    WidgetTester tester, {
    SigFeedback? feedback,
    SigVoiceLoader? voices,
    List<Override> extra = const [],
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          settingsStorageProvider.overrideWithValue(
            SharedPreferencesSettingsStorage(prefs),
          ),
          saveRepositoryProvider.overrideWithValue(saves),
          if (feedback == null)
            feedbackOutputProvider.overrideWithValue(_live(voices))
          else
            feedbackProvider.overrideWithValue(feedback),
          ...extra,
        ],
        child: const SnapCircuitApp(),
      ),
    );
  }
}

/// Pumps real frames for [total] (Flame never settles).
Future<void> run(
  WidgetTester tester, [
  Duration total = const Duration(milliseconds: 600),
]) async {
  const frame = Duration(milliseconds: 16);
  for (var t = Duration.zero; t < total; t += frame) {
    await tester.pump(frame);
  }
}

ProviderContainer containerOf(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(MaterialApp)));

PlayerState playerOf(WidgetTester tester) =>
    containerOf(tester).read(playerControllerProvider).value!.player;

Finder boardFinder() => find.descendant(
  of: find.byType(SigGameplayScreen),
  matching: find.byWidgetPredicate((w) => w is GameWidget),
);

SigBoardGame boardOf(WidgetTester tester) =>
    tester.widget<GameWidget<SigBoardGame>>(boardFinder()).game!;

/// Taps [cell] through the real gesture layer.
Future<void> tapCell(WidgetTester tester, GridPosition cell) async {
  final origin = tester.getTopLeft(boardFinder());
  await tester.tapAt(origin + boardOf(tester).layout.tileRect(cell).center);
}

/// The taps that turn [session]'s board into its level's solution.
List<GridPosition> solutionTaps(Campaign campaign, GameSession session) {
  final level = campaign.byId(session.levelId);
  if (level == null) throw StateError('unknown level ${session.levelId}');
  return [
    for (final p in session.puzzle.board.positions)
      ...List.filled(
        session.puzzle.board
                .tileAt(p)
                .turnsToReach(level.solution.board.tileAt(p).ports) ??
            0,
        p,
      ),
  ];
}

/// A tile the solution never turns (spinning it can never win).
GridPosition idleCell(Campaign campaign, GameSession session) {
  final needed = solutionTaps(campaign, session).toSet();
  return session.puzzle.board.positions.firstWhere((p) {
    final t = session.puzzle.board.tileAt(p);
    return !t.locked && t.type.period > 1 && !needed.contains(p);
  });
}

/// Pumps until [finder] matches, up to [limit].
Future<void> until(
  WidgetTester tester,
  Finder finder, {
  Duration limit = const Duration(seconds: 6),
}) async {
  for (
    var t = Duration.zero;
    t < limit;
    t += const Duration(milliseconds: 16)
  ) {
    if (finder.evaluate().isNotEmpty) return;
    await tester.pump(const Duration(milliseconds: 16));
  }
  throw TestFailure('timed out waiting for $finder');
}
