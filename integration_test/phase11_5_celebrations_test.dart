import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:snap_circuit/features/celebrations/sig_celebration_card.dart';
import 'package:snap_circuit/features/celebrations/sig_celebration_overlay.dart';
import 'package:snap_circuit/features/menu/sig_home_screen.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/progress_state.dart';
import 'package:snap_circuit/services/content/campaign_loader.dart';

import 'support/prod_support.dart';

/// Phase 11.5 on a device (isolated profile, D-057): a real win of
/// milestone level 10 through board taps, then the device and sector
/// celebrations in order, captured mid-reveal and complete. Screens go to
/// `build/evidence/phase5_5/screens/` (moved to `phase11_5/` by the runner).
/// `--dart-define=P115_RECORD=true`: no screenshots and no surface
/// conversion, so the live display (and a screen recording of it) shows
/// every animation frame.
const bool recordMode = bool.fromEnvironment('P115_RECORD');

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const beat = Duration(milliseconds: 900);

  for (final dark in [false, true]) {
    final theme = dark ? 'dark' : 'light';
    testWidgets('milestone celebrations, $theme', (tester) async {
      Future<void> shot(String name) async {
        await tester.pump();
        if (recordMode) return;
        await binding.takeScreenshot('phase5_5/screens/p115_${name}_$theme');
      }

      final profile = await ProdProfile.fresh('celebrate_$theme');
      addTearDown(profile.dispose);
      await profile.prefs.setString('settings.theme_mode', theme);
      final now = DateTime.now().toUtc().millisecondsSinceEpoch;
      final fresh = PlayerState.initial(EconomyConfig.standard, nowMs: now);
      await profile.seed(
        fresh.copyWith(
          progress: ProgressState(
            unlockedLevel: 10,
            bestStars: {
              for (var n = 1; n < 10; n++)
                profile.campaign.byNumber(n)!.id: 1 + n % 3,
            },
          ),
        ),
      );
      if (!recordMode) await binding.convertFlutterSurfaceToImage();
      await profile.launch(tester);
      await until(tester, find.byType(SigHomeScreen));
      await run(tester, beat);
      expect(find.byType(SigCelebrationOverlay), findsNothing);

      await tester.tap(find.textContaining('PLAY  ·  LEVEL 10'));
      await run(tester, beat);
      final session = playerOf(tester).active!;
      final campaign = containerOf(tester).read(campaignProvider).value!;
      for (final cell in solutionTaps(campaign, session)) {
        await tapCell(tester, cell);
        await run(tester, const Duration(milliseconds: 260));
      }
      await until(
        tester,
        find.byType(SigCelebrationOverlay),
        limit: const Duration(seconds: 12),
      );
      await run(tester, const Duration(milliseconds: 1000));
      await shot('01_device_charging');
      await run(tester, const Duration(milliseconds: 500));
      await shot('02_device_ignition');
      await run(tester, const Duration(milliseconds: 1600));
      await shot('03_device_unlocked');
      expect(find.text('NEW DEVICE UNLOCKED'), findsOneWidget);
      expect(find.text('BASIC LAMP'), findsOneWidget);
      expect(playerOf(tester).celebrated, {'device:lamp', 'sector:1'});

      await tester.tap(find.text('CONTINUE'));
      await run(tester, const Duration(milliseconds: 1100));
      await shot('04_sector_charging');
      await run(tester, const Duration(milliseconds: 2000));
      await shot('05_sector_unlocked');
      expect(find.text('RELAY YARD'), findsOneWidget);

      await tester.tap(find.text('ENTER SECTOR'));
      await run(tester, beat);
      expect(find.byType(SigCelebrationCard), findsNothing);
      await shot('06_back_to_victory');
    });
  }
}
