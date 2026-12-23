import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/art/art_rasters.dart';
import 'package:snap_circuit/features/daily/daily_providers.dart';
import 'package:snap_circuit/features/settings/feedback_provider.dart';
import 'package:snap_circuit/game/boosters/booster_type.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/economy/lives_state.dart';
import 'package:snap_circuit/game/feel/signature_moment.dart';
import 'package:snap_circuit/game/progression/overcharge_state.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/progress_state.dart';
import 'package:snap_circuit/game/save/save_codec.dart';
import 'package:snap_circuit/services/audio/sig_feedback.dart';
import 'package:snap_circuit/shared/signature/sig_victory_moment.dart';

import '../../game/board/board_fixtures.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/real_fonts.dart';
import '../../helpers/sig_app.dart';
import '../../services/fake_save_store.dart';

/// Phase 18F §9-§11 in the real game: the victory shows one earned
/// moment with its details and the OVERCHARGE meter, from saved state.
void main() {
  setUpAll(loadRealFonts);
  String id(int n) => 'c${'$n'.padLeft(3, '0')}';

  FakeSaveStore saves(
    int level, {
    int streak = 0,
    Map<String, int> paid = const {},
    OverchargeState? overcharge,
  }) {
    final fresh = PlayerState.initial(EconomyConfig.standard, nowMs: testNowMs);
    return FakeSaveStore()
      ..primary = SaveCodec.encodeText(
        fresh.copyWith(
          progress: ProgressState(
            unlockedLevel: level,
            bestStars: {for (var n = 1; n < level; n++) id(n): 2},
            rewardedStars: paid,
          ),
          lives: LivesState(count: 5, regenAnchorMs: testNowMs),
          overcharge:
              overcharge ?? OverchargeState(streak: streak, best: streak),
        ),
      );
  }

  Future<void> boot(WidgetTester tester, FakeSaveStore store) async {
    await tester.runAsync(loadArtRasters);
    addTearDown(deviceRasters.reset);
    addTearDown(crateRasters.reset);
    addTearDown(boosterRasters.reset);
    addTearDown(worldRasters.reset);
    addTearDown(trophyRasters.reset);
    addTearDown(iconRasters.reset);
    await bootToGame(tester, size: const Size(393, 851), saves: store);
  }

  Future<void> win(WidgetTester tester, int n) async {
    for (final cell in witnessTaps(active(tester), n)) {
      await tapCell(tester, cell);
    }
    await pumpFrames(tester, total: const Duration(seconds: 6));
  }

  testWidgets('a minimum-move first clear on a streak: PERFECT CIRCUIT! '
      'leads, ON FIRE! is an icon, the meter reaches ENERGIZED', (
    tester,
  ) async {
    await boot(tester, saves(52, streak: 2));
    await win(tester, 52);
    expect(player(tester).overcharge.streak, 3);
    expect(find.byType(SigVictoryMoment), findsOneWidget);
    expect(find.text('PERFECT CIRCUIT!'), findsOneWidget);
    // Phase 18F.1 §9.1: one headline; the rest are restrained icons.
    expect(find.textContaining('ON FIRE!'), findsNothing);
    expect(find.bySemanticsLabel('ON FIRE!'), findsOneWidget);
    expect(find.text('OVERCHARGE · ENERGIZED'), findsOneWidget);
    // Option B grants only at the fifth win: nothing claimed at three.
    expect(find.textContaining('+1'), findsNothing);
  });

  testWidgets('Option B: the fifth win shows OVERCHARGED! once, with +1 '
      'HINT landing in the inventory', (tester) async {
    await boot(tester, saves(52, streak: 4));
    final hints = player(tester).inventory.count(BoosterType.hint);
    await win(tester, 52);
    expect(player(tester).overcharge.stage, 5);
    expect(player(tester).inventory.count(BoosterType.hint), hints + 1);
    expect(find.text('OVERCHARGED!'), findsOneWidget);
    expect(find.text('5 wins in a row'), findsOneWidget);
    expect(find.text('+1 HINT'), findsOneWidget);
    expect(find.text('  ·  ${hints + 1} owned'), findsOneWidget);
    // Never "OVERCHARGE · OVERCHARGED", never a second sentence.
    expect(find.textContaining('OVERCHARGE · '), findsNothing);
    expect(find.text('PERFECT CIRCUIT!'), findsNothing);
    expect(find.bySemanticsLabel('PERFECT CIRCUIT!'), findsOneWidget);
  });

  testWidgets('Option B: a Hint already collected today is said honestly', (
    tester,
  ) async {
    final store = saves(
      52,
      overcharge: OverchargeState(
        streak: 4,
        best: 4,
        grantDay: localDayAt(testNowMs),
        grantsToday: 1,
      ),
    );
    await boot(tester, store);
    final hints = player(tester).inventory.count(BoosterType.hint);
    await win(tester, 52);
    expect(player(tester).inventory.count(BoosterType.hint), hints);
    expect(find.text('OVERCHARGED!'), findsOneWidget);
    expect(find.text("Today's streak Hint already collected"), findsOneWidget);
    expect(find.textContaining('+1'), findsNothing);
  });

  testWidgets('a first clear starts the streak at CHARGING', (tester) async {
    await boot(tester, saves(52));
    await win(tester, 52);
    expect(player(tester).overcharge.streak, 1);
    expect(find.text('OVERCHARGE · CHARGING'), findsOneWidget);
    expect(find.textContaining('ON FIRE!'), findsNothing);
  });

  testWidgets('a private-reset replay that pays nothing shows no +0 and no '
      'coin flight; the stars speak and the streak still counts', (
    tester,
  ) async {
    await boot(tester, saves(52, paid: {id(52): 3}));
    final before = player(tester).wallet.balance;
    await win(tester, 52);
    expect(player(tester).wallet.balance, before, reason: 'paid once only');
    expect(find.text('+0'), findsNothing);
    expect(find.text('STARS'), findsOneWidget);
    expect(find.text('3 / 3'), findsOneWidget);
    expect(player(tester).overcharge.streak, 1);
  });

  testWidgets('a first clear that powers a world object says so, with the '
      'accurate next objective (§12.3)', (tester) async {
    await boot(tester, saves(5));
    await win(tester, 5);
    expect(find.text('REACTOR ONLINE!'), findsOneWidget);
    expect(find.text('5 LEVELS TO DISTRICT ONLINE'), findsOneWidget);
  });

  testWidgets('ordinary wins show no world line', (tester) async {
    await boot(tester, saves(6));
    await win(tester, 6);
    expect(find.text('REACTOR ONLINE!'), findsNothing);
    expect(find.textContaining('LEVELS TO'), findsNothing);
  });

  testWidgets('a new player meets the core loop first: no OVERCHARGE '
      'meter before level 6, though the streak already counts (§15)', (
    tester,
  ) async {
    await boot(tester, saves(2, streak: 1));
    await win(tester, 2);
    expect(player(tester).overcharge.streak, 2, reason: 'still counted');
    expect(find.textContaining('OVERCHARGE'), findsNothing);
    expect(find.text('PERFECT CIRCUIT!'), findsNothing, reason: 'trivial');
  });

  testWidgets('level 20 previews the next energy; level 21 greets Plasma '
      'Green on its first play, before the first move (§15)', (tester) async {
    await boot(tester, saves(20));
    await win(tester, 20);
    expect(find.text('NEXT LEVEL · NEW ENERGY: PLASMA GREEN'), findsOneWidget);
  });

  testWidgets('a first play of level 21 names the new energy', (tester) async {
    await boot(tester, saves(21));
    expect(find.text('NEW ENERGY · PLASMA GREEN'), findsOneWidget);
  });

  testWidgets('a replay of level 21 does not announce it again', (
    tester,
  ) async {
    // Level 21 already cleared, the player back on it (PLAY opens it).
    final fresh = PlayerState.initial(EconomyConfig.standard, nowMs: testNowMs);
    final store = FakeSaveStore()
      ..primary = SaveCodec.encodeText(
        fresh.copyWith(
          progress: ProgressState(
            unlockedLevel: 21,
            bestStars: {for (var n = 1; n <= 21; n++) id(n): 2},
          ),
          lives: LivesState(count: 5, regenAnchorMs: testNowMs),
        ),
      );
    await boot(tester, store);
    expect(find.textContaining('NEW ENERGY'), findsNothing);
  });

  testWidgets('a retry of level 21 does not greet the new energy twice', (
    tester,
  ) async {
    final log = SigFeedbackLog();
    await tester.runAsync(loadArtRasters);
    addTearDown(deviceRasters.reset);
    addTearDown(boosterRasters.reset);
    addTearDown(worldRasters.reset);
    addTearDown(iconRasters.reset);
    await bootToGame(
      tester,
      size: const Size(393, 851),
      saves: saves(21),
      extra: [feedbackProvider.overrideWithValue(log)],
    );
    int greetings() =>
        log.played.where((s) => s == SigSound.momentAccent).length;
    expect(greetings(), 1);
    final s = active(tester);
    final cell = spinnable(s, avoid: witnessTaps(s, 21).toSet());
    for (var i = 0; i < s.moveBudget; i++) {
      await tapCell(tester, cell);
    }
    await pumpUntil(tester, find.text('RETRY'));
    await pumpFrames(tester);
    await tester.tap(find.text('RETRY'));
    await pumpFrames(tester, total: const Duration(seconds: 3));
    expect(find.text('NEW ENERGY · PLASMA GREEN'), findsOneWidget);
    expect(greetings(), 1, reason: 'greeted once per level');
  });

  test('no moment, no streak and no preview reserve no band', () {
    bool shows({int streak = 0, int before = 0, bool intro = true}) =>
        SigVictoryMoment.visible(
          pick: MomentPick.none,
          showStreak: intro,
          streak: streak,
          before: before,
        );
    expect(shows(), isFalse, reason: 'the meter draws nothing at 0');
    expect(shows(streak: 1), isTrue);
    expect(shows(before: 3), isTrue, reason: 'a broken streak shows');
    expect(shows(streak: 2, intro: false), isFalse);
  });
}
