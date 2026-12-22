import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/features/events/crate_layers.dart';
import 'package:snap_circuit/features/events/sig_crate_cinematic.dart';
import 'package:snap_circuit/features/events/sig_events_sheet.dart';
import 'package:snap_circuit/features/rewards/reward_art.dart';
import 'package:snap_circuit/features/rewards/scene_frame.dart';
import 'package:snap_circuit/game/boosters/booster_type.dart';
import 'package:snap_circuit/game/economy/daily_reward.dart';
import 'package:snap_circuit/game/events/energy_crate.dart';
import 'package:snap_circuit/game/progression/reward_delta.dart';
import 'package:snap_circuit/services/audio/sig_feedback.dart';

import '../../helpers/real_fonts.dart';
import '../../helpers/render_png.dart';

final GlobalKey _shot = GlobalKey();

/// Phase 18B: the crate is paid and saved before the cinematic, which
/// shows exactly what was saved, cues each stage once and can be skipped.
void main() {
  setUpAll(loadRealFonts);
  final p = SignaturePalette.forBrightness(Brightness.dark);
  const crate = EnergyCrate(CrateTier.charge, [
    DailyCoins(60),
    DailyBooster(BoosterType.hint),
  ]);
  final paid = RewardDelta(coins: 60, boosters: {BoosterType.hint: 1});

  Future<void> frames(WidgetTester tester, Duration total) async {
    const step = Duration(milliseconds: 16);
    for (var t = Duration.zero; t < total; t += step) {
      await tester.pump(step);
    }
  }

  Future<void> host(WidgetTester tester, Widget child, {bool still = false}) {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    return tester.pumpWidget(
      RepaintBoundary(
        key: _shot,
        child: MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(
              size: const Size(390, 844),
              disableAnimations: still,
            ),
            child: Scaffold(
              backgroundColor: p.backgroundTop,
              body: Align(alignment: Alignment.bottomCenter, child: child),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> decode(WidgetTester tester, CrateTier tier) async {
    final l = CrateLayers.of(tier);
    await decodeAll(tester, find.byType(Scaffold), [
      l.base,
      l.lid,
      for (final line in paid.gains) RewardArt.image(line),
      for (final pose in MascotPose.values) ArtAssets.mascotImage(pose),
      SceneBackdrop.image('crate_bay'),
    ]);
  }

  testWidgets('pays first, then opens with what was paid, once', (
    tester,
  ) async {
    final opened = <RewardDelta>[];
    var closed = 0;
    await host(
      tester,
      SigCrateSheet(
        palette: p,
        crate: crate,
        onOpen: () async => paid,
        onOpened: (d) async => opened.add(d),
        onClose: () => closed++,
      ),
    );
    await tester.tap(find.text('OPEN CRATE'));
    await tester.tap(find.text('OPEN CRATE'), warnIfMissed: false);
    await tester.pump();
    expect(opened, [paid]);
    expect(closed, 1);
  });

  testWidgets('a refused crate never opens and can be tried again', (
    tester,
  ) async {
    var opened = 0;
    await host(
      tester,
      SigCrateSheet(
        palette: p,
        crate: crate,
        onOpen: () async => null,
        onOpened: (_) async => opened++,
        onClose: () {},
      ),
    );
    await tester.tap(find.text('OPEN CRATE'));
    await tester.pump();
    expect(opened, 0);
    expect(find.text('OPEN CRATE'), findsOneWidget);
  });

  for (final tier in CrateTier.values) {
    testWidgets('${tier.name}: stages cue once, in order, within budget', (
      tester,
    ) async {
      final log = SigFeedbackLog();
      var done = 0;
      await host(
        tester,
        SigCrateCinematic(
          tier: tier,
          title: SigCrateSheet.tierName(tier),
          lines: paid.gains,
          feedback: log,
          onDone: () => done++,
        ),
      );
      await decode(tester, tier);
      final lead = SigCrateCinematic.leadIn(tier);
      expect(lead.inMilliseconds, inInclusiveRange(1500, 4000));
      await frames(tester, lead * 0.55);
      await capturePng(tester, _shot, '10_crates/${tier.name}_charging');
      await frames(tester, lead * 0.45 + const Duration(seconds: 1));
      await capturePng(tester, _shot, '10_crates/${tier.name}_revealed');
      expect(log.played, [
        SigSound.crateLand,
        SigSound.crateCharge,
        SigSound.lockRelease,
        SigSound.crateOpen,
        SigSound.rewardReveal,
        SigSound.rewardReveal,
      ]);
      expect(find.text('+60'), findsOneWidget);
      expect(find.text('×1'), findsOneWidget);
      await tester.tap(find.text('COLLECT'));
      await frames(tester, const Duration(seconds: 1));
      expect(done, 1);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a tap skips to the settled reveal without replaying cues', (
    tester,
  ) async {
    final log = SigFeedbackLog();
    await host(
      tester,
      SigCrateCinematic(
        tier: CrateTier.surge,
        title: 'SURGE CRATE',
        lines: paid.gains,
        feedback: log,
        onDone: () {},
      ),
    );
    // Past the tap guard (the entrance is still running, so no cue yet).
    await frames(tester, const Duration(milliseconds: 480));
    await tester.tapAt(const Offset(200, 300));
    await frames(tester, const Duration(milliseconds: 100));
    expect(find.text('+60'), findsOneWidget);
    expect(log.played, isEmpty, reason: 'skipped cues stay silent');
    expect(find.text('COLLECT'), findsOneWidget);
  });

  testWidgets('the double tap that opened a crate neither skips nor collects', (
    tester,
  ) async {
    var done = 0;
    await host(
      tester,
      SigCrateCinematic(
        tier: CrateTier.surge,
        title: 'SURGE CRATE',
        lines: paid.gains,
        onDone: () => done++,
      ),
    );
    // Taps in the first moments belong to the OPEN CRATE gesture.
    for (var i = 0; i < 3; i++) {
      await frames(tester, const Duration(milliseconds: 60));
      await tester.tapAt(const Offset(200, 300));
    }
    await frames(tester, const Duration(milliseconds: 100));
    expect(find.text('+60'), findsNothing, reason: 'not skipped');
    // A skip, then an instant second tap: the reveal shows, nothing is
    // collected yet.
    await frames(tester, const Duration(milliseconds: 400));
    await tester.tapAt(const Offset(200, 300));
    await frames(tester, const Duration(milliseconds: 80));
    await tester.tapAt(const Offset(200, 300));
    await frames(tester, const Duration(seconds: 1));
    expect(find.text('+60'), findsOneWidget);
    expect(done, 0, reason: 'collect needs its own tap');
    await tester.tap(find.text('COLLECT'));
    await frames(tester, const Duration(seconds: 1));
    expect(done, 1);
  });

  testWidgets('reduced motion shows the open crate and contents', (
    tester,
  ) async {
    await host(
      tester,
      SigCrateCinematic(
        tier: CrateTier.spark,
        title: 'SPARK CRATE',
        lines: paid.gains,
        onDone: () {},
      ),
      still: true,
    );
    await tester.pump();
    await tester.pump();
    expect(find.text('+60'), findsOneWidget);
  });
}
