import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:snap_circuit/app/shell/hub_tab.dart';
import 'package:snap_circuit/features/cosmetics/sig_looks_banner.dart';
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

/// A live tour for screen recording (Phase 17 continuation): no
/// screenshots, a pumped frame every 16 ms, and human-like pauses
/// between actions. Record with `adb shell screenrecord` while it runs on
/// the isolated test id (D-057).
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  PlayerState seeded() {
    final base = PlayerState.initial(
      EconomyConfig.standard,
      nowMs: DateTime.now().toUtc().millisecondsSinceEpoch,
    );
    return base.copyWith(
      progress: ProgressState(
        unlockedLevel: 263,
        bestStars: {
          for (var n = 1; n < 263; n++) CampaignStructure.levelId(n): 1 + n % 3,
        },
      ),
      wallet: Wallet(balance: 4000),
      cosmetics: CosmeticsState(
        owned: const {'board.walnut', 'palette.sunset', 'world.1'},
        equipped: const {
          CosmeticCategory.board: 'board.walnut',
          CosmeticCategory.palette: 'palette.sunset',
          CosmeticCategory.world: 'world.1',
        },
      ),
    );
  }

  void step(String name) => debugPrint('TOUR $name');

  Future<void> pause(WidgetTester tester, [int ms = 1200]) =>
      run(tester, Duration(milliseconds: ms));

  testWidgets('live tour', (tester) async {
    final profile = await ProdProfile.fresh('p17_recording');
    addTearDown(profile.dispose);
    await profile.seedSeen(seeded());
    await profile.launch(tester);
    await until(tester, find.byType(SigHomeScreen));
    containerOf(tester)
        .read(themeModeControllerProvider.notifier)
        .select(ThemeMode.light);
    await pause(tester, 4000);

    step('journey');
    // Journey: claim everything, coins fly into the counter.
    await tester.tap(find.byType(SigJourneyEntry));
    await until(tester, find.byType(SigJourneyScreen));
    await pause(tester, 1500);
    await tester.tap(find.textContaining('CLAIM ALL'));
    await pause(tester, 3000);
    await tester.tap(find.bySemanticsLabel('Back'));
    await pause(tester);

    // Play a level with an equipped board, palette and world skin.
    await tester.tap(find.text('PLAY  ·  LEVEL 263'));
    await until(tester, boardFinder(), limit: const Duration(seconds: 10));
    await pause(tester, 2000);
    final session = playerOf(tester).active!;
    final campaign = containerOf(tester).read(campaignProvider).value!;
    for (final cell in solutionTaps(campaign, session)) {
      await tapCell(tester, cell);
      await pause(tester, 520);
    }
    step('victory');
    await pause(tester, 3500);

    // The Looks shop: buy a frame, celebrate, see it on Home.
    // System back from the result to the hub, then the Store.
    await tester.binding.handlePopRoute();
    await pause(tester, 1500);
    containerOf(tester).read(hubTabProvider.notifier).select(SigHubTab.store);
    await pause(tester, 1500);
    step('looks');
    await tester.tap(find.byType(SigLooksBanner));
    await pause(tester, 2000);
    step('frames tab');
    await tester.tap(find.textContaining('FRAMES').first);
    await pause(tester, 1200);
    final frame = CosmeticCatalog.frames[2];
    step('frame tile');
    await tester.tap(find.text(frame.name).first);
    await pause(tester, 2000);
    step('buy');
    await tester.tap(find.text('BUY · 500'));
    await pause(tester, 1200);
    await tester.tap(find.text('BUY FOR 500'));
    await pause(tester, 3000);
    step('great');
    await tester.tap(find.text('GREAT'));
    await pause(tester);
    await tester.tap(find.bySemanticsLabel('Back'));
    await pause(tester);
    containerOf(tester).read(hubTabProvider.notifier).select(SigHubTab.home);
    await pause(tester, 3000);
    await tester.tap(
      find.byWidgetPredicate(
        (w) => w is Semantics && w.properties.label == 'Profile',
      ),
    );
    await pause(tester, 3000);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -500));
    await pause(tester, 3000);
  });
}
