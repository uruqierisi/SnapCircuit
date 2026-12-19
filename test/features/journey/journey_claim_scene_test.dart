import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/features/rewards/reward_art.dart';
import 'package:snap_circuit/features/rewards/sig_reward_reveal.dart';
import 'package:snap_circuit/game/boosters/booster_type.dart';
import 'package:snap_circuit/game/progression/reward_delta.dart';

import '../../helpers/real_fonts.dart';
import '../../helpers/render_png.dart';

final GlobalKey _shot = GlobalKey();

/// Phase 18C §7: the Journey Claim All scene for the owner's case
/// (26 rewards: 360 coins, 1 Hammer, 2 Hints, 1 Undo, 1 Free Turn).
void main() {
  setUpAll(loadRealFonts);
  final delta = RewardDelta(
    coins: 360,
    boosters: {
      BoosterType.hammer: 1,
      BoosterType.hint: 2,
      BoosterType.undo: 1,
      BoosterType.freeTurn: 1,
    },
  );
  final pylon = ArtAssets.badge('journey_pylon');

  for (final (w, h) in const [(320.0, 568.0), (360.0, 740.0), (412.0, 915.0)]) {
    testWidgets('claim all fits at ${w.toInt()} with the pylon and Ohmi', (
      tester,
    ) async {
      tester.view.physicalSize = Size(w * 3, h * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        RepaintBoundary(
          key: _shot,
          child: MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: Column(
                  children: [
                    // Journey text that must not show through the scene.
                    const Text('JOURNEY REWARDS'),
                    TextButton(
                      onPressed: () => showRewardReveal(
                        context,
                        delta: delta,
                        title: '26 REWARDS CLAIMED',
                        caption: 'Journey Rewards · levels 10–260',
                        intensity: RewardIntensity.major,
                        source: pylon,
                      ),
                      child: const Text('go'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await decodeAll(tester, find.text('go'), [
        for (final l in delta.gains) RewardArt.image(l),
        ResizeImage(AssetImage(pylon), width: 384),
        for (final pose in MascotPose.values) ArtAssets.mascotImage(pose),
      ]);
      await tester.tap(find.text('go'));
      // Part 2: the pylon charges first, then bursts as the rewards land.
      var t = 0;
      for (final (at, name) in const [(700, 'charge'), (1350, 'burst')]) {
        for (; t < at; t += 16) {
          await tester.pump(const Duration(milliseconds: 16));
        }
        await capturePng(tester, _shot, '40_journey/${name}_${w.toInt()}');
      }
      for (; t < 4000; t += 16) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(tester.takeException(), isNull);
      expect(find.text('+360'), findsOneWidget);
      expect(find.text('×2'), findsOneWidget, reason: 'two hints');
      expect(find.text('×1'), findsNWidgets(3));
      final collect = tester.getRect(find.text('COLLECT'));
      expect(collect.bottom, lessThanOrEqualTo(h));
      await capturePng(tester, _shot, '40_journey/claim_all_${w.toInt()}');
    });
  }
}
