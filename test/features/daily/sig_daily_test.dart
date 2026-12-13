import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/features/daily/daily_providers.dart';
import 'package:snap_circuit/features/daily/sig_challenge_sheet.dart';
import 'package:snap_circuit/features/daily/sig_daily_sheet.dart';
import 'package:snap_circuit/features/gameplay/player_controller.dart';
import 'package:snap_circuit/features/gameplay/sig_gameplay_screen.dart';
import 'package:snap_circuit/game/daily/daily_challenge.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/levels/campaign.dart';
import 'package:snap_circuit/game/progression/daily_state.dart';
import 'package:snap_circuit/game/state/session_phase.dart';
import 'package:snap_circuit/services/content/campaign_loader.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/real_fonts.dart';
import '../../helpers/sig_app.dart';

const _palettes = {
  'light': SignaturePalette.light,
  'dark': SignaturePalette.darkMode,
};

/// Builds challenges on the test thread (no isolate in widget tests).
final _syncBuilder = dailyBuilderProvider.overrideWithValue(
  (day, Campaign c) async => DailyChallenge.build(day, c),
);

Future<void> _tap(WidgetTester tester, String label) async {
  await tester.tap(find.bySemanticsLabel(label));
  await pumpFrames(tester, total: const Duration(seconds: 1));
}

void main() {
  setUpAll(loadRealFonts);
  const config = EconomyConfig.standard;

  testWidgets('the daily reward is claimed once from Home and saved', (
    tester,
  ) async {
    final saves = seededSaves(20);
    await bootToMenu(tester, saves: saves, extra: [_syncBuilder]);
    await _tap(tester, 'Daily reward, ready to claim');
    expect(find.byType(SigDailySheet), findsOneWidget);
    expect(find.bySemanticsLabel('Day 1, 30 coins, today'), findsOneWidget);
    expect(find.text('A missed day never resets your progress.'), findsOne);

    await tester.tap(find.text('CLAIM 30 COINS'));
    await pumpFrames(tester, total: const Duration(seconds: 1));
    expect(player(tester).wallet.balance, 230);
    expect(player(tester).daily.claims, 1);
    expect(find.text('Collected 30 coins.'), findsOneWidget);
    final saved = jsonDecode(saves.primary!) as Map<String, Object?>;
    expect((saved['daily']! as Map)['claims'], 1);

    await _tap(tester, 'Daily reward, claimed today');
    expect(find.text('CLAIMED · BACK TOMORROW'), findsOneWidget);
    await tester.tap(find.text('CLAIMED · BACK TOMORROW'));
    await pumpFrames(tester, total: const Duration(milliseconds: 400));
    expect(player(tester).wallet.balance, 230, reason: 'no second claim');
    await tester.tap(find.text('CLOSE'));
    await pumpFrames(tester, total: const Duration(seconds: 1));
    expect(find.byType(SigDailySheet), findsNothing);
  });

  testWidgets('the daily challenge plays free, pays once, and goes home', (
    tester,
  ) async {
    await bootToMenu(tester, saves: seededSaves(20), extra: [_syncBuilder]);
    await _tap(tester, "Daily challenge, today's reward available");
    await pumpUntil(tester, find.text('PLAY CHALLENGE'));
    expect(find.byType(SigChallengeSheet), findsOneWidget);
    await tester.tap(find.text('PLAY CHALLENGE'));
    await pumpFrames(tester, total: const Duration(seconds: 1));
    expect(find.byType(SigGameplayScreen), findsOneWidget);
    expect(find.bySemanticsLabel('Daily challenge'), findsOneWidget);

    final c = container(tester);
    final session = active(tester);
    final day = DailyIds.dayOf(session.levelId)!;
    final level = c.read(dailyBuiltProvider)[day]!.level;
    expect(player(tester).lives.count, config.maxLives);
    final witness = level.solution.board;
    bool playing() => player(tester).active?.phase is Playing;
    for (final pos in witness.positions) {
      while (playing() &&
          active(tester).puzzle.board.tileAt(pos).ports !=
              witness.tileAt(pos).ports) {
        c.read(playerControllerProvider.notifier).play((s) => s.rotate(pos));
        await tester.pump(const Duration(milliseconds: 16));
      }
    }
    await pumpUntil(
      tester,
      find.text('DAILY CHALLENGE COMPLETE'),
      limit: const Duration(seconds: 8),
    );
    expect(find.text('DAILY CHALLENGE COMPLETE'), findsOneWidget);
    expect(player(tester).wallet.balance, 200 + config.dailyChallengeCoins);
    expect(player(tester).daily.challengeWins, 1);
    expect(player(tester).progress.unlockedLevel, 20, reason: 'campaign kept');

    await pumpFrames(tester, total: const Duration(seconds: 3));
    await tester.tap(find.text('DONE'));
    await pumpFrames(tester, total: const Duration(seconds: 1));
    expect(find.byType(SigGameplayScreen), findsNothing);
    expect(
      find.bySemanticsLabel('Daily challenge, completed today'),
      findsOneWidget,
    );
  });

  for (final MapEntry(key: theme, value: p) in _palettes.entries) {
    for (final size in const [Size(320, 640), Size(393, 873)]) {
      testWidgets('daily sheets fit ${size.width}x${size.height} in $theme', (
        tester,
      ) async {
        tester.view
          ..physicalSize = size
          ..devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final campaign = Campaign.parse(
          File(CampaignLoader.assetPath).readAsStringSync(),
        );
        final puzzle = DailyChallenge.fallback(20000, campaign);
        for (final sheet in <Widget>[
          SigDailySheet(
            palette: p,
            data: (
              cycle: config.dailyRewards,
              claims: 9,
              canClaim: true,
              voltage: 3,
              window: 7,
              voltageBonus: config.voltageBonusCoins,
            ),
            onClaim: () {},
            onClose: () {},
          ),
          SigChallengeSheet(
            palette: p,
            data: (
              puzzle: puzzle,
              rewardOpen: true,
              reward: 60,
              inProgress: false,
              wins: 4,
            ),
            onPlay: () {},
            onClose: () {},
          ),
        ]) {
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                backgroundColor: p.scrim,
                body: Align(alignment: Alignment.bottomCenter, child: sheet),
              ),
            ),
          );
          await tester.pump();
          expect(tester.takeException(), isNull);
        }
        expect(find.text('PLAY CHALLENGE'), findsOneWidget);
        expect(
          SigChallengeSheet.dateText(LocalDay.of(2026, 12, 14)),
          'MONDAY 14 DEC',
        );
      });
    }
  }
}
