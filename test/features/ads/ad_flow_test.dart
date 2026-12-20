import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/features/ads/ad_providers.dart';
import 'package:snap_circuit/features/ads/sig_dev_ad_sheet.dart';
import 'package:snap_circuit/features/ads/sig_watch_earn.dart';
import 'package:snap_circuit/features/daily/daily_providers.dart';
import 'package:snap_circuit/features/gameplay/player_controller.dart';
import 'package:snap_circuit/game/ads/ad_config.dart';
import 'package:snap_circuit/game/ads/ad_state.dart';
import 'package:snap_circuit/game/ads/power_charge.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/progress_state.dart';
import 'package:snap_circuit/game/purchases/purchase_ledger.dart';
import 'package:snap_circuit/game/save/save_codec.dart';
import 'package:snap_circuit/game/state/session_phase.dart';
import 'package:snap_circuit/services/ads/ad_service.dart';
import 'package:snap_circuit/services/ads/dev_ad_service.dart';
import 'package:snap_circuit/services/content/campaign_loader.dart';
import 'package:snap_circuit/shared/signature/sig_failure.dart';
import 'package:snap_circuit/shared/signature/sig_panels.dart';
import 'package:snap_circuit/shared/signature/sig_recovery_tile.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/real_fonts.dart';
import '../../helpers/sig_app.dart';
import '../../services/fake_ad_service.dart';
import '../../services/fake_save_store.dart';

FakeSaveStore _saves({
  int unlocked = 20,
  AdState ads = AdState.empty,
  PurchaseLedger? purchases,
}) {
  final fresh = PlayerState.initial(EconomyConfig.standard, nowMs: testNowMs);
  final state = PlayerState(
    progress: ProgressState(unlockedLevel: unlocked),
    wallet: fresh.wallet,
    lives: fresh.lives,
    ads: ads,
    purchases: purchases,
  );
  return FakeSaveStore()..primary = SaveCodec.encodeText(state);
}

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.tap(f);
  await pumpFrames(tester, total: const Duration(seconds: 1));
}

Map<String, Object?> _savedAds(FakeSaveStore saves) =>
    (jsonDecode(saves.primary!) as Map<String, Object?>)['ads']!
        as Map<String, Object?>;

void main() {
  setUpAll(loadRealFonts);

  group('provider selection', () {
    Future<DevAdOutcome> never(AdKind _) async => DevAdOutcome.cancelled;

    test('a release build never gets the development fake', () {
      for (final devAds in [false, true]) {
        expect(
          adServiceFor(release: true, devAds: devAds, present: never),
          isA<NoAdService>(),
        );
      }
      expect(
        adServiceFor(release: false, devAds: false, present: never),
        isA<NoAdService>(),
      );
      expect(
        adServiceFor(release: false, devAds: true, present: never),
        isA<DevAdService>(),
      );
    });

    test('no provider shows nothing and fails safely', () async {
      const none = NoAdService();
      expect(none.isLive, isFalse);
      expect(none.isReady(AdKind.rewarded), isFalse);
      expect(await none.show(AdKind.rewarded), isA<AdFailed>());
    });

    test(
      'the dev fake models loading, offline, cancel and interrupt',
      () async {
        var next = DevAdOutcome.completed;
        final dev = DevAdService((_) async => next, loadDelay: Duration.zero);
        await dev.initialize();
        expect(dev.isReady(AdKind.rewarded), isTrue);
        final first = await dev.show(AdKind.rewarded);
        expect(first, isA<AdCompleted>());
        expect(dev.isReady(AdKind.rewarded), isFalse, reason: 'used up');
        expect(
          (await dev.show(AdKind.rewarded) as AdFailed).failure,
          AdFailure.noFill,
        );

        await dev.load(AdKind.rewarded);
        next = DevAdOutcome.completed;
        final second = await dev.show(AdKind.rewarded) as AdCompleted;
        expect(second.token, isNot((first as AdCompleted).token));

        await dev.load(AdKind.rewarded);
        next = DevAdOutcome.cancelled;
        expect(await dev.show(AdKind.rewarded), isA<AdCancelled>());
        await dev.load(AdKind.rewarded);
        next = DevAdOutcome.interrupted;
        expect(await dev.show(AdKind.rewarded), isA<AdInterrupted>());

        dev.offline = true;
        await dev.load(AdKind.rewarded);
        expect(dev.isReady(AdKind.rewarded), isFalse);
        expect(
          (await dev.show(AdKind.rewarded) as AdFailed).failure,
          AdFailure.offline,
        );
        await dev.dispose();
        expect(await dev.show(AdKind.interstitial), isA<AdFailed>());
      },
    );
  });

  // Watch & Earn is the Home placement while Power Charge is switched off.
  const watchEarnOnly = AdConfig(
    powerCharge: PowerChargeConfig(enabled: false),
  );

  testWidgets('without an ad provider, Home offers no Watch & Earn', (
    tester,
  ) async {
    await bootToMenu(
      tester,
      saves: _saves(),
      extra: [adConfigProvider.overrideWithValue(watchEarnOnly)],
    );
    expect(find.byType(SigWatchEarnEntry), findsOneWidget);
    expect(find.text('ENERGY'), findsNothing);
  });

  testWidgets('Watch & Earn pays only completed views, once each', (
    tester,
  ) async {
    final ads = ScriptedAdService(
      results: [
        const AdCompleted('a1'),
        const AdCancelled(),
        const AdInterrupted(),
        const AdCompleted('a1'), // a duplicated reward callback
      ],
    );
    final saves = _saves();
    await bootToMenu(
      tester,
      saves: saves,
      extra: [
        adServiceProvider.overrideWithValue(ads),
        adConfigProvider.overrideWithValue(watchEarnOnly),
      ],
    );
    final start = player(tester).wallet.balance;
    await _tap(tester, find.text('ENERGY'));
    expect(find.text('WATCH & EARN'), findsOneWidget);
    expect(
      find.text('Optional. Ads are never needed to play.'),
      findsOneWidget,
    );

    await _tap(tester, find.text('WATCH AD · 30 coins'));
    expect(player(tester).wallet.balance, start + 30);
    expect(_savedAds(saves)['watched'], 1, reason: 'saved with the reward');

    await _tap(tester, find.text('WATCH AD · 30 coins'));
    expect(find.text('AD CLOSED EARLY · NO REWARD'), findsOneWidget);
    await _tap(tester, find.text('WATCH AD · 30 coins'));
    expect(find.text('AD CLOSED EARLY · NO REWARD'), findsOneWidget);
    await _tap(tester, find.text('WATCH AD · 30 coins'));
    expect(find.text('REWARD ALREADY COLLECTED'), findsOneWidget);
    expect(player(tester).wallet.balance, start + 30, reason: 'paid once');

    // Offline: nothing loaded, nothing shown, nothing paid.
    ads.ready.clear();
    await _tap(tester, find.text('WATCH AD · 30 coins'));
    expect(find.text('NO AD AVAILABLE RIGHT NOW'), findsOneWidget);
    expect(ads.shown, hasLength(4));
    expect(player(tester).ads.watchedOn(localDayAt(testNowMs)), 1);
  });

  testWidgets('out of moves, a completed ad adds moves for free', (
    tester,
  ) async {
    final ads = ScriptedAdService(results: [const AdCompleted('m1')]);
    await bootToGame(
      tester,
      saves: _saves(),
      extra: [adServiceProvider.overrideWithValue(ads)],
    );
    final c = container(tester);
    final session = active(tester);
    final cell = session.puzzle.board.positions.firstWhere(
      (p) => session.puzzle.board.tileAt(p).rotatesMeaningfully,
    );
    while (player(tester).active?.phase is Playing) {
      c.read(playerControllerProvider.notifier).play((s) => s.rotate(cell));
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(player(tester).active?.phase, isA<OutOfMoves>());
    await pumpFrames(tester, total: const Duration(seconds: 2));
    final before = player(tester);
    await _tap(tester, find.text('AD · +5'));
    final after = player(tester);
    expect(after.active!.moveBudget, before.active!.moveBudget + 5);
    expect(after.active!.phase, isA<Playing>());
    expect(after.wallet.balance, before.wallet.balance);
    expect(ads.shown, [AdKind.rewarded]);
  });

  for (final removed in [false, true]) {
    testWidgets(
      removed
          ? 'Remove Ads owners never get an interstitial at the break'
          : 'an interstitial shows only at the break after a win',
      (tester) async {
        final ads = ScriptedAdService(results: [const AdCompleted('i1')]);
        // Level 15: no milestone, so no celebration precedes the break.
        final saves = _saves(
          unlocked: 15,
          ads: const AdState(completions: 2),
          purchases: removed
              ? PurchaseLedger(
                  transactions: const ['GPA.1'],
                  entitlements: const ['remove_ads'],
                )
              : null,
        );
        await bootToGame(
          tester,
          saves: saves,
          extra: [
            adServiceProvider.overrideWithValue(ads),
            adConfigProvider.overrideWithValue(
              const AdConfig(interstitialFirstLevel: 1, quietAfterLaunchMs: 0),
            ),
          ],
        );
        final c = container(tester);
        final campaign = c.read(campaignProvider).value!;
        final session = active(tester);
        final witness = campaign.byId(session.levelId)!.solution.board;
        bool playing() => player(tester).active?.phase is Playing;
        for (final pos in witness.positions) {
          while (playing() &&
              active(tester).puzzle.board.tileAt(pos).ports !=
                  witness.tileAt(pos).ports) {
            c
                .read(playerControllerProvider.notifier)
                .play((s) => s.rotate(pos));
            await tester.pump(const Duration(milliseconds: 16));
          }
        }
        await pumpFrames(tester, total: const Duration(seconds: 4));
        expect(ads.shown, isEmpty, reason: 'never during play or the victory');
        expect(player(tester).ads.completions, 3);

        await _tap(tester, find.text('NEXT LEVEL'));
        await pumpFrames(tester, total: const Duration(seconds: 1));
        if (removed) {
          expect(ads.shown, isEmpty);
        } else {
          expect(ads.shown, [AdKind.interstitial]);
          expect(player(tester).ads.completions, 0);
          expect(_savedAds(saves)['lastInterstitialMs'], isNotNull);
        }
        expect(player(tester).active, isNotNull, reason: 'next level started');
      },
    );
  }

  for (final dark in [false, true]) {
    final theme = dark ? 'dark' : 'light';
    final p = SignaturePalette.forBrightness(
      dark ? Brightness.dark : Brightness.light,
    );
    testWidgets('ad surfaces fit 320x640 in $theme', (tester) async {
      tester.view
        ..physicalSize = const Size(320, 640)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      for (final sheet in <Widget>[
        for (final watched in [0, 2, 3])
          SigWatchEarnSheet(
            palette: p,
            config: AdConfig.standard,
            watched: watched,
            onWatch: () async => null,
            onClose: () {},
          ),
        for (final kind in AdKind.values)
          SigDevAdSheet(palette: p, kind: kind, onDone: (_) {}),
        SigFailure(
          palette: p,
          t: 1,
          goals: const [],
          lives: 3,
          time: 0,
          recovery: [
            SigRecovery(label: 'UNDO', onPressed: () {}),
            SigRecovery(label: 'FREE TURN', onPressed: () {}),
            SigRecovery(label: '+5 MOVES', coins: 75, onPressed: () {}),
            SigRecovery(label: 'AD · +5 MOVES', onPressed: () {}),
          ],
        ),
        SigOutOfLives(
          palette: p,
          behind: const SizedBox.shrink(),
          lives: 0,
          maxLives: 5,
          millisUntilNext: 60000,
          regen: const Duration(minutes: 30),
          onMenu: () {},
          onWatchAd: () {},
        ),
      ]) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Align(alignment: Alignment.bottomCenter, child: sheet),
            ),
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull, reason: '$sheet');
      }
    });
  }
}
