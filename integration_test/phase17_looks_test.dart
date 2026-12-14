import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:snap_circuit/app/shell/hub_tab.dart';
import 'package:snap_circuit/features/journey/sig_journey_entry.dart';
import 'package:snap_circuit/features/journey/sig_journey_screen.dart';
import 'package:snap_circuit/features/menu/sig_home_screen.dart';
import 'package:snap_circuit/features/settings/theme_mode_controller.dart';
import 'package:snap_circuit/game/cosmetics/cosmetic_catalog.dart';
import 'package:snap_circuit/game/cosmetics/cosmetics_state.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/economy/wallet.dart';
import 'package:snap_circuit/game/levels/campaign_structure.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/progress_state.dart';
import 'package:snap_circuit/services/content/campaign_loader.dart';

import 'support/prod_support.dart';

/// Phase 17 continuation evidence (isolated profile, D-057): the Looks
/// shop, a real purchase and its celebration, the redesigned Profile, an
/// equipped look in play with a tile caught mid-turn, and Journey coins
/// in flight. Screens go to `build/evidence/phase17/looks_*`.
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const beat = Duration(milliseconds: 900);

  PlayerState seeded(int level, {int coins = 200, CosmeticsState? looks}) {
    final base = PlayerState.initial(
      EconomyConfig.standard,
      nowMs: DateTime.now().toUtc().millisecondsSinceEpoch,
    );
    return base.copyWith(
      progress: ProgressState(
        unlockedLevel: level,
        bestStars: {
          for (var n = 1; n < level; n++)
            CampaignStructure.levelId(n): 1 + n % 3,
        },
      ),
      wallet: Wallet(balance: coins),
      cosmetics: looks ?? CosmeticsState.empty,
    );
  }

  Future<void> shot(String name) =>
      binding.takeScreenshot('phase17/looks_$name').then((_) {});

  Future<void> tap(WidgetTester tester, Finder f) async {
    await tester.tap(f.first);
    await run(tester, beat);
  }

  testWidgets('looks shop, purchase, celebration and profile', (tester) async {
    final profile = await ProdProfile.fresh('p17_looks');
    addTearDown(profile.dispose);
    await profile.seedSeen(seeded(263, coins: 9000));
    await binding.convertFlutterSurfaceToImage();
    await profile.launch(tester);
    await until(tester, find.byType(SigHomeScreen));
    containerOf(tester)
        .read(themeModeControllerProvider.notifier)
        .select(ThemeMode.dark);
    await run(tester, beat);
    containerOf(tester).read(hubTabProvider.notifier).select(SigHubTab.store);
    await run(tester, beat);
    await shot('01_store_banner');
    await tap(tester, find.bySemanticsLabel(RegExp('^Looks shop')));
    await shot('02_boards');
    await tap(tester, find.bySemanticsLabel(RegExp('^World skins')));
    await shot('03_worlds');
    await tap(tester, find.bySemanticsLabel(RegExp('^Victory effects')));
    await shot('04_victory');
    await tap(tester, find.bySemanticsLabel(RegExp('^Profile frames')));
    final frame = CosmeticCatalog.frames[2];
    await tap(tester, find.bySemanticsLabel('${frame.name}, 500 coins'));
    await shot('05_sheet');
    await tap(tester, find.text('BUY · 500'));
    await tap(tester, find.text('BUY FOR 500'));
    await run(tester, const Duration(milliseconds: 300));
    await shot('06_unlocked');
    expect(
      playerOf(tester).cosmetics.equippedIn(CosmeticCategory.frame),
      frame.id,
    );
    expect(playerOf(tester).wallet.balance, 8500);
    await tap(tester, find.text('GREAT'));
    await tap(tester, find.bySemanticsLabel('Back'));
    containerOf(tester).read(hubTabProvider.notifier).select(SigHubTab.home);
    await run(tester, beat);
    await shot('07_home_frame');
    await tap(
      tester,
      find.byWidgetPredicate(
        (w) => w is Semantics && w.properties.label == 'Profile',
      ),
    );
    await shot('08_profile');
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -500));
    await run(tester, beat);
    await shot('09_profile_records');
  });

  testWidgets('equipped look in play and journey coins in flight', (
    tester,
  ) async {
    final profile = await ProdProfile.fresh('p17_skin');
    addTearDown(profile.dispose);
    await profile.seedSeen(
      seeded(
        263,
        looks: CosmeticsState(
          owned: const {'board.walnut', 'palette.sunset', 'world.1'},
          equipped: const {
            CosmeticCategory.board: 'board.walnut',
            CosmeticCategory.palette: 'palette.sunset',
            CosmeticCategory.world: 'world.1',
          },
        ),
      ),
    );
    await binding.convertFlutterSurfaceToImage();
    await profile.launch(tester);
    await until(tester, find.byType(SigHomeScreen));
    containerOf(tester)
        .read(themeModeControllerProvider.notifier)
        .select(ThemeMode.light);
    await run(tester, beat);

    await tester.tap(find.byType(SigJourneyEntry));
    await until(tester, find.byType(SigJourneyScreen));
    await run(tester, beat);
    await tester.tap(find.textContaining('CLAIM ALL'));
    await run(tester, const Duration(milliseconds: 330));
    await shot('10_journey_flight');
    await run(tester, beat);
    await shot('11_journey_rolled');
    await tap(tester, find.bySemanticsLabel('Back'));

    await tester.tap(find.text('PLAY  ·  LEVEL 263'));
    await until(tester, boardFinder(), limit: const Duration(seconds: 10));
    await run(tester, beat);
    await shot('12_skin_board');
    final session = playerOf(tester).active!;
    final campaign = containerOf(tester).read(campaignProvider).value!;
    final taps = solutionTaps(campaign, session);
    await tapCell(tester, taps.first);
    await run(tester, const Duration(milliseconds: 90));
    await shot('13_mid_turn');
    for (final cell in taps.skip(1)) {
      await tapCell(tester, cell);
      await run(tester, const Duration(milliseconds: 220));
    }
    await run(tester, const Duration(milliseconds: 900));
    await shot('14_skin_victory');
  });
}
