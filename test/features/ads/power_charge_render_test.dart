import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/features/ads/power_charge/power_charge_phase.dart';
import 'package:snap_circuit/features/ads/power_charge/sig_power_charge_screen.dart';
import 'package:snap_circuit/features/rewards/scene_frame.dart';
import 'package:snap_circuit/game/ads/power_charge.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/real_fonts.dart';
import '../../helpers/render_png.dart';

/// Host renders of every POWER CHARGE state at the review sizes (Phase
/// 18E). Without `--dart-define=EVIDENCE_OUT=<dir>` they only check that
/// each state lays out without an exception.
void main() {
  setUpAll(loadRealFonts);
  final shot = GlobalKey();

  Future<void> show(
    WidgetTester tester,
    Size size, {
    required int charged,
    PowerChargeWatcher? onWatch,
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      RepaintBoundary(
        key: shot,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          home: SigPowerChargeScreen(
            // A fresh state for every pump.
            key: UniqueKey(),
            config: PowerChargeConfig.standard,
            charged: charged,
            coins: 1840,
            untilReset: () => const Duration(hours: 7, minutes: 42, seconds: 9),
            onWatch: onWatch ?? (_) async => PowerChargeWatch.unavailable,
            onClose: () {},
            simulated: true,
          ),
        ),
      ),
    );
    await decodeAll(tester, find.byType(SigPowerChargeScreen), [
      SceneBackdrop.image('power_charge_lab'),
      for (final pose in MascotPose.values) ArtAssets.mascotImage(pose),
      for (final r in ['coin', 'booster_hint'])
        ResizeImage(AssetImage(ArtAssets.reward(r)), width: 96),
    ]);
    await pumpFrames(tester, total: const Duration(milliseconds: 400));
  }

  Future<void> tapWatch(WidgetTester tester) async {
    await tester.tap(find.textContaining('WATCH VIDEO'));
    await tester.pump();
  }

  for (final size in const [
    Size(320, 568),
    Size(360, 740),
    Size(390, 844),
    Size(412, 915),
  ]) {
    final tag = '${size.width.toInt()}x${size.height.toInt()}';

    testWidgets('$tag ready, part charged and complete', (tester) async {
      for (final charged in [0, 1, 2, 3]) {
        await show(tester, size, charged: charged);
        expect(tester.takeException(), isNull);
        await capturePng(tester, shot, 'power_charge/${tag}_charged$charged');
      }
    });

    testWidgets('$tag charging and the final surge', (tester) async {
      await show(
        tester,
        size,
        charged: 2,
        onWatch: (report) async {
          report(PowerChargePhase.rewardPending);
          return PowerChargeWatch.rewarded;
        },
      );
      await tapWatch(tester);
      // Elapsed: 0.7 s fill, 1.5 s current, 2.3 s reward flight, 3.1 s
      // final surge.
      for (final name in ['fill', 'current', 'reward', 'surge']) {
        await pumpFrames(
          tester,
          total: Duration(milliseconds: name == 'fill' ? 700 : 800),
        );
        await capturePng(tester, shot, 'power_charge/${tag}_charging_$name');
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('$tag every failure state', (tester) async {
      for (final result in [
        PowerChargeWatch.unavailable,
        PowerChargeWatch.offline,
        PowerChargeWatch.interrupted,
        PowerChargeWatch.cancelled,
        PowerChargeWatch.refused,
      ]) {
        await show(tester, size, charged: 1, onWatch: (_) async => result);
        await tapWatch(tester);
        await pumpFrames(tester, total: const Duration(milliseconds: 400));
        expect(find.text(result.phase.message!), findsOneWidget);
        await capturePng(tester, shot, 'power_charge/${tag}_${result.name}');
      }
    });

    testWidgets('$tag loading', (tester) async {
      final never = Completer<PowerChargeWatch>();
      await show(tester, size, charged: 0, onWatch: (_) => never.future);
      await tapWatch(tester);
      await pumpFrames(tester, total: const Duration(milliseconds: 400));
      expect(find.text('Loading video…'), findsOneWidget);
      await capturePng(tester, shot, 'power_charge/${tag}_loading');
      never.complete(PowerChargeWatch.cancelled);
      await pumpFrames(tester);
    });
  }
}
