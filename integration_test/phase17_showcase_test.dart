import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:snap_circuit/app/shell/hub_tab.dart';
import 'package:snap_circuit/features/journey/sig_journey_entry.dart';
import 'package:snap_circuit/features/journey/sig_journey_screen.dart';
import 'package:snap_circuit/features/menu/sig_home_screen.dart';
import 'package:snap_circuit/features/purchases/purchase_providers.dart';
import 'package:snap_circuit/features/settings/theme_mode_controller.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/levels/campaign_structure.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/progress_state.dart';
import 'package:snap_circuit/services/content/campaign_loader.dart';
import 'package:snap_circuit/services/purchases/dev_purchase_service.dart';

import 'support/prod_support.dart';

/// Phase 17 evidence on a device (isolated profile, D-057): Home in both
/// themes, Journey Rewards, the Power Spin, the device album, a Power Deal
/// in the debug test store, and Normal / Hard / Super Hard victories won
/// through real board taps. Screens go to `build/evidence/phase17/*`.
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const beat = Duration(milliseconds: 900);

  PlayerState seeded(int level) =>
      PlayerState.initial(
        EconomyConfig.standard,
        nowMs: DateTime.now().toUtc().millisecondsSinceEpoch,
      ).copyWith(
        progress: ProgressState(
          unlockedLevel: level,
          bestStars: {
            for (var n = 1; n < level; n++)
              CampaignStructure.levelId(n): 1 + n % 3,
          },
        ),
      );

  Future<void> shot(String name) =>
      binding.takeScreenshot('phase17/$name').then((_) {});

  Future<void> tab(WidgetTester tester, SigHubTab t) async {
    containerOf(tester).read(hubTabProvider.notifier).select(t);
    await run(tester, beat);
  }

  testWidgets('home, journey, spin, album and power deal', (tester) async {
    final profile = await ProdProfile.fresh('p17_tour');
    addTearDown(profile.dispose);
    await profile.seedSeen(seeded(263));
    await binding.convertFlutterSurfaceToImage();
    await profile.launch(
      tester,
      extra: [
        purchaseServiceProvider.overrideWithValue(
          DevPurchaseService(
            (_) async => DevPurchaseChoice.cancel,
            nonConsumables: const {'remove_ads'},
            now: () => DateTime.now().millisecondsSinceEpoch,
          ),
        ),
        acceptSandboxProvider.overrideWithValue(true),
      ],
    );
    await until(tester, find.byType(SigHomeScreen));
    final themes = containerOf(tester)
        .read(themeModeControllerProvider.notifier);
    themes.select(ThemeMode.light);
    await run(tester, beat);
    await shot('01_home_light');
    themes.select(ThemeMode.dark);
    await run(tester, beat);
    await shot('02_home_dark');

    await tester.tap(find.byType(SigJourneyEntry));
    await until(tester, find.byType(SigJourneyScreen));
    await run(tester, beat);
    await shot('03_journey');
    final before = playerOf(tester).wallet.balance;
    await tester.tap(find.textContaining('CLAIM ALL'));
    await run(tester, beat);
    await shot('04_journey_claimed');
    expect(playerOf(tester).wallet.balance, greaterThan(before));
    await tester.tap(find.bySemanticsLabel('Back'));
    await run(tester, beat);

    await tester.tap(find.bySemanticsLabel(RegExp('^Power spin')));
    await run(tester, beat);
    await shot('05_spin_ready');
    await tester.tap(find.text('SPIN  ·  FREE TODAY'));
    await run(tester, const Duration(milliseconds: 1500));
    await shot('06_spin_turning');
    await run(tester, const Duration(seconds: 5));
    await shot('07_spin_reveal');
    expect(playerOf(tester).rewards.spin.spins, 1);
    await tester.tap(find.text('COLLECT'));
    await run(tester, const Duration(seconds: 2));

    await tab(tester, SigHubTab.devices);
    await shot('08_album_original');
    final station = find.bySemanticsLabel(RegExp('^Charging Station'));
    await tester.scrollUntilVisible(
      station,
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await run(tester, beat);
    await shot('09_album_world_series');
    await tester.tap(station);
    await run(tester, beat);
    await shot('10_device_detail');
    await tester.tap(find.bySemanticsLabel('Back'));
    await run(tester, beat);

    await tab(tester, SigHubTab.store);
    await shot('11_store_power_deal');
    await tab(tester, SigHubTab.home);
    await tester.tap(
      find.byWidgetPredicate(
        (w) => w is Semantics && w.properties.label == 'Profile',
      ),
    );
    await run(tester, beat);
    await shot('12_profile');
  });

  for (final (level, name) in [
    (261, 'normal'),
    (268, 'hard'),
    (269, 'super_hard'),
  ]) {
    testWidgets('victory: $name (level $level)', (tester) async {
      final profile = await ProdProfile.fresh('p17_$name');
      addTearDown(profile.dispose);
      await profile.seedSeen(seeded(level));
      await binding.convertFlutterSurfaceToImage();
      await profile.launch(tester);
      await until(tester, find.byType(SigHomeScreen));
      await run(tester, beat);
      await tester.tap(find.text('PLAY  ·  LEVEL $level'));
      await until(tester, boardFinder(), limit: const Duration(seconds: 10));
      await run(tester, beat);
      await shot('v_${name}_01_board');
      final session = playerOf(tester).active!;
      final campaign = containerOf(tester).read(campaignProvider).value!;
      final def = campaign.byId(session.levelId)!;
      debugPrint('P17_LEVEL $level difficulty=${def.difficulty.name}');
      for (final cell in solutionTaps(campaign, session)) {
        await tapCell(tester, cell);
        await run(tester, const Duration(milliseconds: 220));
      }
      for (final (i, wait) in [(1, 500), (2, 400), (3, 400), (4, 500)]) {
        await run(tester, Duration(milliseconds: wait));
        await shot('v_${name}_02_sequence_$i');
      }
      await run(tester, const Duration(milliseconds: 3500));
      await shot('v_${name}_03_results');
      expect(
        playerOf(tester).progress.bestStars[CampaignStructure.levelId(level)],
        greaterThan(0),
      );
    });
  }
}
