import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:snap_circuit/features/ads/ad_providers.dart';
import 'package:snap_circuit/features/ads/sig_dev_ad_sheet.dart';
import 'package:snap_circuit/features/daily/daily_providers.dart';
import 'package:snap_circuit/features/menu/sig_home_screen.dart';
import 'package:snap_circuit/game/ads/ad_config.dart';
import 'package:snap_circuit/game/ads/power_charge.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/economy/lives_state.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/progress_state.dart';
import 'package:snap_circuit/services/ads/dev_ad_service.dart';

import 'support/prod_support.dart';

/// Phase 11 on a device (isolated profile, D-057), with the **development
/// fake** ad provider: a labelled test sheet, never a real ad, no network.
/// Watch & Earn pays a finished view, pays nothing for an early close, and
/// the Out of Lives panel restores a life. Screens go to
/// `build/evidence/phase5_5/screens/` (moved to `phase11/` by the runner).
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const beat = Duration(milliseconds: 900);

  for (final dark in [false, true]) {
    final theme = dark ? 'dark' : 'light';
    testWidgets('watch and earn, $theme', (tester) async {
      Future<void> shot(String name) async {
        await tester.pump();
        await binding.takeScreenshot('phase5_5/screens/p11_${name}_$theme');
      }

      final profile = await ProdProfile.fresh('ads_$theme');
      addTearDown(profile.dispose);
      await profile.prefs.setString('settings.theme_mode', theme);
      final now = DateTime.now().toUtc().millisecondsSinceEpoch;
      final fresh = PlayerState.initial(EconomyConfig.standard, nowMs: now);
      await profile.seedSeen(
        PlayerState(
          progress: ProgressState(
            unlockedLevel: 30,
            bestStars: {
              for (var n = 1; n < 30; n++)
                profile.campaign.byNumber(n)!.id: 1 + n % 3,
            },
          ),
          wallet: fresh.wallet,
          lives: fresh.lives,
        ),
      );
      final ads = DevAdService(presentDevAd);
      await ads.initialize();
      await binding.convertFlutterSurfaceToImage();
      await profile.launch(
        tester,
        extra: [
          adServiceProvider.overrideWithValue(ads),
          // Watch & Earn is the Home entry only with POWER CHARGE off
          // (D-094); POWER CHARGE has its own scenes (Phase 18E).
          adConfigProvider.overrideWithValue(
            const AdConfig(powerCharge: PowerChargeConfig(enabled: false)),
          ),
        ],
      );
      await until(tester, find.byType(SigHomeScreen));
      await run(tester, beat);
      await shot('01_home_energy');

      await tester.tap(find.text('ENERGY'));
      await run(tester, beat);
      await shot('02_watch_sheet');
      final before = playerOf(tester).wallet.balance;
      await tester.tap(find.text('WATCH AD · 30 coins'));
      await run(tester, beat);
      expect(find.text('DEVELOPMENT TEST AD'), findsOneWidget);
      await shot('03_dev_ad');
      await tester.tap(find.text('FINISH VIEW'));
      await run(tester, beat);
      expect(playerOf(tester).wallet.balance, before + 30);
      await shot('04_rewarded');

      await run(tester, const Duration(milliseconds: 400)); // reload
      await tester.tap(find.text('WATCH AD · 30 coins'));
      await run(tester, beat);
      await tester.tap(find.text('CLOSE EARLY'));
      await run(tester, beat);
      expect(find.text('AD CLOSED EARLY · NO REWARD'), findsOneWidget);
      expect(playerOf(tester).wallet.balance, before + 30);
      await shot('05_closed_early');
      final today = localDayAt(DateTime.now().toUtc().millisecondsSinceEpoch);
      expect(playerOf(tester).ads.watchedOn(today), 1);
    });
  }

  testWidgets('out of lives, a finished view restores a life', (tester) async {
    final profile = await ProdProfile.fresh('ads_lives');
    addTearDown(profile.dispose);
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    final fresh = PlayerState.initial(EconomyConfig.standard, nowMs: now);
    await profile.seedSeen(
      PlayerState(
        progress: ProgressState(
          unlockedLevel: 30,
          bestStars: {
            for (var n = 1; n < 30; n++) profile.campaign.byNumber(n)!.id: 2,
          },
        ),
        wallet: fresh.wallet,
        lives: LivesState(count: 0, regenAnchorMs: now),
      ),
    );
    final ads = DevAdService(presentDevAd);
    await ads.initialize();
    await binding.convertFlutterSurfaceToImage();
    await profile.launch(
      tester,
      extra: [adServiceProvider.overrideWithValue(ads)],
    );
    await until(tester, find.byType(SigHomeScreen));
    await run(tester, beat);
    await tester.tap(find.textContaining('PLAY  ·  LEVEL 30'));
    await run(tester, beat);
    await until(tester, find.text('WATCH AD · +1 LIFE'));
    await tester.pump();
    await binding.takeScreenshot('phase5_5/screens/p11_06_out_of_lives');
    await tester.tap(find.text('WATCH AD · +1 LIFE'));
    await run(tester, beat);
    await tester.tap(find.text('FINISH VIEW'));
    await run(tester, beat);
    expect(playerOf(tester).lives.count, 1);
    await tester.pump();
    await binding.takeScreenshot('phase5_5/screens/p11_07_life_restored');
  });
}
