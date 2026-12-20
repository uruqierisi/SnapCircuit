import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/features/ads/ad_providers.dart';
import 'package:snap_circuit/features/ads/power_charge/power_charge_flow.dart';
import 'package:snap_circuit/features/ads/power_charge/sig_power_charge_chrome.dart';
import 'package:snap_circuit/features/ads/power_charge/sig_power_charge_entry.dart';
import 'package:snap_circuit/features/ads/power_charge/sig_power_charge_screen.dart';
import 'package:snap_circuit/features/daily/daily_providers.dart';
import 'package:snap_circuit/features/gameplay/player_controller.dart';
import 'package:snap_circuit/game/ads/ad_state.dart';
import 'package:snap_circuit/game/ads/power_charge.dart';
import 'package:snap_circuit/game/boosters/booster_type.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/progress_state.dart';
import 'package:snap_circuit/game/save/save_codec.dart';
import 'package:snap_circuit/services/ads/ad_service.dart';

import '../../helpers/fake_settings_storage.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/real_fonts.dart';
import '../../helpers/sig_app.dart';
import '../../services/fake_ad_service.dart';
import '../../services/fake_save_store.dart';

FakeSaveStore _saves({AdState ads = AdState.empty}) {
  final fresh = PlayerState.initial(EconomyConfig.standard, nowMs: testNowMs);
  final state = PlayerState(
    progress: ProgressState(unlockedLevel: 20),
    wallet: fresh.wallet,
    lives: fresh.lives,
    ads: ads,
  );
  return FakeSaveStore()..primary = SaveCodec.encodeText(state);
}

Map<String, Object?> _savedAds(FakeSaveStore saves) =>
    (jsonDecode(saves.primary!) as Map<String, Object?>)['ads']!
        as Map<String, Object?>;

/// Taps and lets the charge sequence (2.6 s) and the route finish.
Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.tap(f);
  await pumpFrames(tester, total: const Duration(milliseconds: 3200));
}

final Finder _watch = find.textContaining('WATCH VIDEO');
final Finder _retry = find.text('TRY AGAIN');

void main() {
  setUpAll(loadRealFonts);

  testWidgets('without an ad provider there is no Power Charge', (
    tester,
  ) async {
    await bootToMenu(tester, saves: _saves());
    expect(find.byType(SigPowerChargeEntry), findsOneWidget);
    expect(find.text('CHARGE'), findsNothing);
  });

  testWidgets('three charges pay exactly once each, only for completed '
      'videos', (tester) async {
    final ads = ScriptedAdService(
      results: [
        const AdCompleted('t1'),
        const AdCancelled(),
        const AdInterrupted(),
        const AdCompleted('t1'), // a duplicated completion callback
        const AdCompleted('t2'),
        const AdCompleted('t3'),
      ],
    );
    final saves = _saves();
    await bootToMenu(
      tester,
      saves: saves,
      extra: [adServiceProvider.overrideWithValue(ads)],
    );
    final start = player(tester).wallet.balance;
    final hints = player(tester).inventory.count(BoosterType.hint);
    await _tap(tester, find.text('CHARGE'));
    expect(find.text(SigPowerChargeChrome.title), findsOneWidget);
    expect(find.text(SigPowerChargeChrome.explanation), findsOneWidget);
    expect(find.textContaining('Resets in'), findsOneWidget);
    expect(find.bySemanticsLabel('Close'), findsOneWidget);

    await _tap(tester, find.text('WATCH VIDEO  ·  CHARGE 1'));
    expect(player(tester).wallet.balance, start + 15);
    expect(_savedAds(saves)['watched'], 1, reason: 'saved with the reward');
    expect(find.text('CHARGED'), findsOneWidget);

    await _tap(tester, find.text('WATCH VIDEO  ·  CHARGE 2'));
    expect(find.textContaining('closed early'), findsOneWidget);
    await _tap(tester, _retry);
    expect(find.textContaining('interrupted'), findsOneWidget);
    await _tap(tester, _retry);
    expect(find.textContaining('No reward was taken'), findsOneWidget);
    expect(player(tester).wallet.balance, start + 15, reason: 'paid once');

    await _tap(tester, _retry);
    expect(player(tester).wallet.balance, start + 40);
    await _tap(tester, find.text('WATCH VIDEO  ·  CHARGE 3'));
    expect(player(tester).wallet.balance, start + 80);
    expect(player(tester).inventory.count(BoosterType.hint), hints + 1);
    expect(find.textContaining('fully charged'), findsOneWidget);
    expect(find.text('DONE'), findsOneWidget);
    expect(_watch, findsNothing, reason: 'no fourth video today');
    expect(ads.shown, hasLength(6));

    await _tap(tester, find.text('DONE'));
    expect(find.text(SigPowerChargeChrome.title), findsNothing);
    expect(find.bySemanticsLabel(RegExp('fully charged')), findsOneWidget);
  });

  testWidgets('rapid taps request one video', (tester) async {
    final ads = ScriptedAdService(results: [const AdCompleted('only')]);
    await bootToMenu(
      tester,
      saves: _saves(),
      extra: [adServiceProvider.overrideWithValue(ads)],
    );
    await _tap(tester, find.text('CHARGE'));
    final button = find.text('WATCH VIDEO  ·  CHARGE 1');
    await tester.tap(button);
    await tester.tap(button, warnIfMissed: false);
    await tester.tap(button, warnIfMissed: false);
    await pumpFrames(tester, total: const Duration(seconds: 3));
    expect(ads.shown, hasLength(1));
  });

  testWidgets('no video loaded: unavailable, nothing paid', (tester) async {
    final ads = ScriptedAdService(ready: {});
    await bootToMenu(
      tester,
      saves: _saves(),
      extra: [adServiceProvider.overrideWithValue(ads)],
    );
    final start = player(tester).wallet.balance;
    await _tap(tester, find.text('CHARGE'));
    await _tap(tester, find.text('WATCH VIDEO  ·  CHARGE 1'));
    expect(find.textContaining('No video available'), findsOneWidget);
    expect(ads.shown, isEmpty);
    expect(player(tester).wallet.balance, start);
  });

  testWidgets('a provider reporting offline pays nothing', (tester) async {
    final ads = ScriptedAdService(results: [const AdFailed(AdFailure.offline)]);
    await bootToMenu(
      tester,
      saves: _saves(),
      extra: [adServiceProvider.overrideWithValue(ads)],
    );
    await _tap(tester, find.text('CHARGE'));
    await _tap(tester, find.text('WATCH VIDEO  ·  CHARGE 1'));
    expect(find.textContaining('offline'), findsOneWidget);
  });

  testWidgets('a day already charged opens complete', (tester) async {
    final day = localDayAt(testNowMs);
    await bootToMenu(
      tester,
      saves: _saves(ads: AdState(day: day, watched: 3)),
      extra: [adServiceProvider.overrideWithValue(ScriptedAdService())],
    );
    await _tap(tester, find.text('CHARGE'));
    expect(find.text('CHARGED'), findsNWidgets(3));
    expect(find.text('DONE'), findsOneWidget);
  });

  testWidgets('opens by itself after three wins, once a day', (tester) async {
    final saves = _saves();
    late BuildContext ctx;
    late WidgetRef ref;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...appOverrides(storage: FakeSettingsStorage(), saves: saves),
          adServiceProvider.overrideWithValue(ScriptedAdService()),
        ],
        child: MaterialApp(
          home: Consumer(
            builder: (context, r, _) {
              ctx = context;
              ref = r;
              // Keep the player loaded, as the app does.
              r.watch(playerControllerProvider);
              return const Scaffold();
            },
          ),
        ),
      ),
    );
    await pumpFrames(tester);

    Future<bool> atBreak() async {
      final opened = powerChargeAtBreak(ctx, ref);
      await pumpFrames(tester, total: const Duration(seconds: 2));
      return opened;
    }

    final rounds = ref.read(powerChargeRoundsProvider.notifier);
    rounds
      ..won()
      ..won();
    expect(await atBreak(), isFalse, reason: 'two wins');
    rounds.won();
    final first = powerChargeAtBreak(ctx, ref);
    await pumpFrames(tester, total: const Duration(seconds: 2));
    expect(find.text(SigPowerChargeChrome.title), findsOneWidget);
    expect(_savedAds(saves)['presentedDay'], localDayAt(testNowMs));
    await _tap(tester, find.bySemanticsLabel('Close'));
    expect(find.text(SigPowerChargeChrome.title), findsNothing);
    expect(await first, isTrue);
    expect(await atBreak(), isFalse, reason: 'once a day');
  });

  for (final size in const [
    Size(320, 568),
    Size(360, 740),
    Size(390, 844),
    Size(412, 915),
  ]) {
    testWidgets('fits ${size.width.toInt()}x${size.height.toInt()}', (
      tester,
    ) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      for (final charged in [0, 2, 3]) {
        await tester.pumpWidget(
          MaterialApp(
            home: SigPowerChargeScreen(
              config: PowerChargeConfig.standard,
              charged: charged,
              coins: 123456,
              untilReset: () => const Duration(hours: 5, minutes: 4),
              onWatch: (_) async => throw StateError('not in this test'),
              onClose: () {},
              simulated: true,
            ),
          ),
        );
        await pumpFrames(tester, total: const Duration(milliseconds: 300));
        expect(tester.takeException(), isNull, reason: '$size $charged');
      }
    });
  }
}
