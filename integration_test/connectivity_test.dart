import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:snap_circuit/features/connectivity/connectivity_controller.dart';
import 'package:snap_circuit/features/connectivity/require_online.dart';
import 'package:snap_circuit/features/connectivity/sig_connection_overlay.dart';
import 'package:snap_circuit/features/menu/sig_home_screen.dart';
import 'package:snap_circuit/game/connectivity/connection_monitor.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/progress_state.dart';
import 'package:snap_circuit/services/connectivity/http_reachability.dart';

import 'support/prod_support.dart';

/// Mandatory internet (D-067) against the emulator's real network, on the
/// isolated test profile. The host script `scripts/device/
/// connectivity_drive.sh` watches for the `P67:` markers below and
/// switches Wi-Fi, mobile data and airplane mode on the device.
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized()
    ..framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  Future<void> shot(WidgetTester tester, String name) async {
    await tester.pump();
    await binding.takeScreenshot('phase5_5/screens/p67_$name');
  }

  /// Waits in wall-clock time for [finder], pumping frames.
  Future<void> waitFor(
    WidgetTester tester,
    Finder finder, {
    Duration limit = const Duration(seconds: 90),
  }) async {
    final clock = Stopwatch()..start();
    while (finder.evaluate().isEmpty) {
      if (clock.elapsed > limit) fail('timed out waiting for $finder');
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  /// Pumps frames for [d] of wall-clock time.
  Future<void> hold(WidgetTester tester, Duration d) async {
    final clock = Stopwatch()..start();
    while (clock.elapsed < d) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  /// Asks the host to change the network, then gives it time to act.
  Future<void> host(WidgetTester tester, String step) async {
    debugPrint('P67:$step');
    await hold(tester, const Duration(seconds: 6));
  }

  Future<ProdProfile> seeded() async {
    final profile = await ProdProfile.fresh('connectivity');
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    await profile.seedSeen(
      PlayerState.initial(EconomyConfig.standard, nowMs: now).copyWith(
        progress: ProgressState(
          unlockedLevel: 3,
          bestStars: {
            profile.campaign.byNumber(1)!.id: 3,
            profile.campaign.byNumber(2)!.id: 2,
          },
        ),
      ),
    );
    return profile;
  }

  final real = [
    reachabilityProvider.overrideWithValue(HttpReachability()),
    connectivityConfigProvider.overrideWithValue(
      const ConnectivityConfig(playCheckMs: 4000),
    ),
  ];

  testWidgets('real network: switching, loss mid-level, recovery', (
    tester,
  ) async {
    final profile = await seeded();
    addTearDown(profile.dispose);
    await binding.convertFlutterSurfaceToImage();
    await profile.launch(tester, extra: real);
    await waitFor(tester, find.byType(SigHomeScreen));
    await hold(tester, const Duration(seconds: 3));
    expect(find.byType(SigConnectionOverlay), findsNothing);

    await tester.tap(find.textContaining('PLAY  ·  LEVEL 3'));
    await hold(tester, const Duration(seconds: 2));
    final session = playerOf(tester).active!;
    await tapCell(tester, session.puzzle.board.positions.first);
    await hold(tester, const Duration(seconds: 1));
    final moves = playerOf(tester).active!.movesUsed;
    final lives = playerOf(tester).lives;
    final coins = playerOf(tester).wallet.balance;

    // Wi-Fi off, mobile data on: still online, play continues.
    await host(tester, 'WIFI_OFF');
    await hold(tester, const Duration(seconds: 15));
    expect(find.byType(SigConnectionOverlay), findsNothing);
    await host(tester, 'WIFI_ON');

    // Both off: the overlay pauses play after the grace period.
    await host(tester, 'ALL_OFF');
    await waitFor(tester, find.byType(SigConnectionOverlay));
    await hold(tester, const Duration(milliseconds: 800));
    await shot(tester, '01_lost_in_level');
    expect(playerOf(tester).active!.movesUsed, moves);
    expect(playerOf(tester).lives, lives);
    expect(playerOf(tester).wallet.balance, coins);

    await host(tester, 'ALL_ON');
    await waitFor(tester, find.text('CONNECTED'));
    await shot(tester, '02_reconnected');
    await tester.tap(find.text('CONTINUE'));
    await hold(tester, const Duration(seconds: 1));
    expect(find.byType(SigConnectionOverlay), findsNothing);
    expect(playerOf(tester).active!.attemptId, session.attemptId);
    expect(playerOf(tester).active!.movesUsed, moves);
    await shot(tester, '03_resumed');
  });

  testWidgets('real network: launch in airplane mode, then recover', (
    tester,
  ) async {
    final profile = await seeded();
    addTearDown(profile.dispose);
    // A fresh process: the launch check runs again.
    resetConnectionStartupCheck();
    await host(tester, 'AIRPLANE_ON');
    await binding.convertFlutterSurfaceToImage();
    await profile.launch(tester, extra: real);
    await waitFor(tester, find.byType(SigConnectionOverlay));
    await hold(tester, const Duration(milliseconds: 800));
    await shot(tester, '04_launch_offline');
    expect(find.text('CLOSE'), findsOneWidget);
    await tester.tap(find.text('RECONNECT'));
    await waitFor(tester, find.textContaining('STILL OFFLINE'));
    await shot(tester, '05_still_offline');

    await host(tester, 'AIRPLANE_OFF');
    await waitFor(tester, find.text('CONNECTED'));
    await tester.tap(find.text('CONTINUE'));
    await hold(tester, const Duration(seconds: 1));
    expect(find.byType(SigConnectionOverlay), findsNothing);
    debugPrint('P67:DONE');
  });
}
