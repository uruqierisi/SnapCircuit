import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/features/gameplay/sig_gameplay_screen.dart';
import 'package:snap_circuit/features/menu/sig_home_screen.dart';
import 'package:snap_circuit/features/settings/feedback_provider.dart';
import 'package:snap_circuit/features/settings/preferences_controller.dart';
import 'package:snap_circuit/game/board/sig_board_game.dart';
import 'package:snap_circuit/game/boosters/booster_type.dart';
import 'package:snap_circuit/game/progression/progress_view.dart';
import 'package:snap_circuit/services/audio/sig_feedback.dart';
import 'package:snap_circuit/shared/signature/sig_hud.dart';
import 'package:snap_circuit/shared/signature/sig_victory.dart';

import '../../game/board/board_fixtures.dart';
import '../../helpers/fake_settings_storage.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/real_fonts.dart';
import '../../helpers/sig_app.dart';

void main() {
  setUpAll(loadRealFonts);

  testWidgets('boosters are visibly unavailable and never consume anything', (
    tester,
  ) async {
    await bootToGame(tester);
    final before = player(tester);
    final tools = find.bySemanticsLabel(RegExp(', not available yet\$'));
    expect(tools, findsNWidgets(BoosterType.values.length));
    expect(find.text('BOOSTERS · COMING IN A FUTURE UPDATE'), findsOneWidget);
    for (final t in tools.evaluate().toList()) {
      await tester.tap(find.byWidget(t.widget), warnIfMissed: false);
    }
    await pumpFrames(tester);
    final after = player(tester);
    expect(after.wallet.balance, before.wallet.balance);
    expect(after.active?.movesUsed, before.active?.movesUsed);
    expect(after.active?.history, before.active?.history);
  });

  testWidgets('sounds follow real events and stop with the screen', (
    tester,
  ) async {
    final log = SigFeedbackLog();
    await bootToGame(tester, extra: [feedbackProvider.overrideWithValue(log)]);
    log.played.clear();
    await tapCell(tester, spinnable(active(tester)));
    await pumpFrames(tester);
    expect(log.played, containsAllInOrder([SigSound.tap, SigSound.rotate]));
    expect(log.played, contains(SigSound.snap));

    // A tap off the board plays nothing.
    log.played.clear();
    await tester.tapAt(const Offset(4, 400));
    await pumpFrames(tester);
    expect(log.played, isEmpty);

    // A tap, then leaving at once: the delayed snap never fires.
    await tapCell(tester, spinnable(active(tester)));
    await tester.pumpWidget(const SizedBox.shrink());
    log.played.clear();
    await tester.pump(const Duration(seconds: 1));
    expect(log.played, isEmpty);
  });

  testWidgets('the reduced-motion preference reaches the board and panels', (
    tester,
  ) async {
    await bootToGame(
      tester,
      storage: FakeSettingsStorage({
        PreferencesController.reducedMotionKey: 'true',
      }),
    );
    expect(sigGame(tester).reducedMotion, isTrue);
    for (final p in witnessTaps(active(tester), 1)) {
      await tapCell(tester, p);
    }
    await pumpFrames(tester, total: const Duration(milliseconds: 800));
    expect(find.byType(SigVictory), findsOneWidget, reason: 'no long wait');
    expect(tester.widget<SigVictory>(find.byType(SigVictory)).t, 1);
  });

  testWidgets('dark theme gives the gameplay screen the dark palette', (
    tester,
  ) async {
    await bootToGame(
      tester,
      storage: FakeSettingsStorage({'settings.theme_mode': 'dark'}),
    );
    expect(tester.widget<SigHud>(find.byType(SigHud)).palette.dark, isTrue);
  });

  for (final size in const [
    Size(360, 640),
    Size(412, 915),
    Size(600, 1000),
    Size(1000, 700),
  ]) {
    testWidgets('gameplay fits a ${size.width}x${size.height} screen', (
      tester,
    ) async {
      await bootToGame(tester, size: size, saves: seededSaves(40));
      expect(tester.takeException(), isNull);
      final area = tester.getSize(gameFinder());
      final layout = SigBoardGame.layoutFor(
        sigGame(tester).scene,
        area.width,
        area.height,
      );
      expect(
        (Offset.zero & area).inflate(0.5).contains(layout.assembly.topLeft) &&
            (Offset.zero & area)
                .inflate(0.5)
                .contains(layout.assembly.bottomRight),
        isTrue,
        reason: 'the board and its devices stay on screen',
      );
    });
  }

  testWidgets('every primary control exposes a tap action to screen readers', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await bootToMenu(tester);
    for (final label in ['MAP', 'DEVICES', 'Settings']) {
      expect(
        tester.getSemantics(find.bySemanticsLabel(label)),
        isSemantics(hasTapAction: true),
        reason: label,
      );
    }
    expect(
      tester.getSemantics(find.bySemanticsLabel(RegExp('^PLAY'))),
      isSemantics(isButton: true, hasTapAction: true),
    );
    await tapPlay(tester);
    expect(
      tester.getSemantics(find.bySemanticsLabel('Pause')),
      isSemantics(isButton: true, hasTapAction: true),
    );
    handle.dispose();
  });

  test('the menu hero never spoils an unsolved level', () {
    final campaign = bundledCampaign();
    ProgressView view(int unlocked) => ProgressView(
      levels: 100,
      unlockedLevel: unlocked,
      stars: [for (var n = 1; n <= 100; n++) n < unlocked ? 1 : 0],
    );
    final early = SigHomeScreen.heroFor(campaign, view(1));
    expect(early.puzzle.board, level(1).solution.board);
    final later = SigHomeScreen.heroFor(campaign, view(9));
    expect(later.puzzle.board, level(5).solution.board);
    expect(later.analysis.isSolved, isTrue);
  });

  testWidgets('a saved, unsettled win is settled exactly once on open', (
    tester,
  ) async {
    var won = sessionFor(1);
    for (final p in witnessTaps(won, 1)) {
      won = rotated(won, p);
    }
    final saves = seededSaves(1, active: won);
    await bootToMenu(tester, saves: saves);
    final coins = player(tester).wallet.balance;
    await tapPlay(tester);
    await pumpUntil(tester, find.byType(SigVictory));
    await pumpFrames(tester, total: const Duration(seconds: 3));
    expect(find.byType(SigGameplayScreen), findsOneWidget);
    final reward = tester.widget<SigVictory>(find.byType(SigVictory)).reward;
    expect(reward, greaterThan(0));
    expect(player(tester).wallet.balance, coins + reward);
    expect(player(tester).progress.unlockedLevel, 2);
    expect(player(tester).active, isNull);
  });
}
