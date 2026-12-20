import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/app/art/art_rasters.dart';
import 'package:snap_circuit/features/celebrations/celebration_timeline.dart';
import 'package:snap_circuit/features/celebrations/milestone_sequence.dart';
import 'package:snap_circuit/features/celebrations/sector_complete_painter.dart';
import 'package:snap_circuit/features/celebrations/sig_milestone_scene.dart';
import 'package:snap_circuit/game/milestones/milestone.dart';
import 'package:snap_circuit/game/progression/device_roster.dart';
import 'package:snap_circuit/shared/signature/sig_ohmi_actor.dart';

import '../../helpers/real_fonts.dart';
import '../../helpers/render_png.dart';

final GlobalKey _shot = GlobalKey();

/// Phase 18D: Sector Complete and World Complete play full screen with
/// the production island, device and trophy art.
void main() {
  setUpAll(loadRealFonts);

  const sector = ZoneMilestone(sector: 7, featured: DeviceModel.teslaCoil);
  const world = WorldMilestone(world: 3, worlds: 20);
  const finale = CampaignMilestone(levels: 10000, stars: 29500);

  Future<int> scene(
    WidgetTester tester,
    Milestone m, {
    required double t,
    Size size = const Size(360, 740),
    double textScale = 1,
    EdgeInsets safe = EdgeInsets.zero,
    String? shot,
  }) async {
    tester.view.physicalSize = size * 3;
    tester.view.devicePixelRatio = 3;
    tester.view.padding = FakeViewPadding(
      top: safe.top * 3,
      bottom: safe.bottom * 3,
    );
    addTearDown(tester.view.reset);
    var taps = 0;
    await tester.pumpWidget(
      RepaintBoundary(
        key: _shot,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: SigMilestoneScene(
            milestone: m,
            t: t,
            time: t * 3 + (t >= 1 ? 1.5 : 0),
            onContinue: () => taps++,
          ),
        ),
      ),
    );
    await tester.runAsync(loadArtRasters);
    await decodeAll(tester, find.byType(SigMilestoneScene), [
      for (final pose in MascotPose.values) ArtAssets.mascotImage(pose),
    ]);
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();
    if (shot != null) await capturePng(tester, _shot, '70_milestones/$shot');
    expect(tester.takeException(), isNull);
    return taps;
  }

  group('sector sequence', () {
    test('energy reaches each completed module in order, then the new one', () {
      const done = 3;
      expect(MilestoneSequence.front(0, done), -MilestoneSequence.entry);
      expect(MilestoneSequence.front(CelebrationTimeline.ignite, done), 2);
      expect(MilestoneSequence.front(1, done), 3);
      final times = [
        for (var i = 0; i < done - 1; i++) MilestoneSequence.nodeTime(i, done)!,
      ];
      expect(times, orderedEquals([...times]..sort()));
      expect(MilestoneSequence.nodeTime(done - 1, done), isNull);
      // Lit in flow order, locked sectors never light.
      expect(MilestoneSequence.nodeLit(0.2, 0, done), greaterThan(0));
      expect(MilestoneSequence.nodeLit(0.2, 2, done), 0);
      expect(MilestoneSequence.nodeLit(1, done, done), 1);
      expect(MilestoneSequence.nodeLit(1, done + 1, done), 0);
    });

    test('modules stay inside the stage at every phone width', () {
      for (final size in const [Size(288, 300), Size(380, 420)]) {
        final s = SectorCompletePainter.nodeSize(size, 5);
        for (final p in SectorCompletePainter.nodes(size, 5)) {
          expect(
            p.dx - s * SectorCompletePainter.featured / 2,
            greaterThanOrEqualTo(0),
          );
          expect(
            p.dx + s * SectorCompletePainter.featured / 2,
            lessThanOrEqualTo(size.width),
          );
        }
      }
    });
  });

  test('copy comes from the real progression data', () {
    final s = SigMilestoneScene.copyOf(sector);
    // Global sector 7 is the third sector of World 2.
    expect(s.tag, 'SECTOR 2 COMPLETE');
    expect(s.opened, 'SECTOR 3 UNLOCKED');
    expect(s.detail, 'Levels 701–800 are live.');
    expect(s.action, 'ENTER SECTOR 3');
    final w = SigMilestoneScene.copyOf(world);
    expect(w.tag, 'WORLD 3 COMPLETE');
    expect(w.action, 'ENTER WORLD 4');
    final f = SigMilestoneScene.copyOf(finale);
    expect(f.action, 'CONTINUE');
    expect(f.tag, 'FINAL WORLD COMPLETE');
  });

  test('Ohmi watches the charge, then is proud or celebrates', () {
    expect(SigMilestoneScene.actOf(sector, 0.3), OhmiAct.watch);
    expect(SigMilestoneScene.actOf(sector, 0.9), OhmiAct.proud);
    expect(SigMilestoneScene.actOf(world, 0.9), OhmiAct.celebrate);
  });

  testWidgets('the action waits for the reveal, then works once tapped', (
    tester,
  ) async {
    expect(await scene(tester, sector, t: 0.5), 0);
    expect(find.text('ENTER SECTOR 3').hitTestable(), findsNothing);
    await scene(tester, sector, t: 1);
    await tester.tap(find.text('ENTER SECTOR 3'));
    await tester.pump();
  });

  for (final (name, m) in [
    ('sector', sector as Milestone),
    ('world', world as Milestone),
    ('finale', finale as Milestone),
  ]) {
    for (final t in const [0.3, 0.56, 1.0]) {
      testWidgets('$name at t=$t renders at 360x740', (tester) async {
        await scene(tester, m, t: t, shot: '${name}_t${(t * 100).round()}');
      });
    }
    for (final (size, scale) in const [
      (Size(320, 568), 1.0),
      (Size(320, 568), 1.3),
      (Size(390, 844), 1.3),
      (Size(412, 915), 1.0),
    ]) {
      testWidgets('$name fits ${size.width.toInt()}x${size.height.toInt()} '
          'at text $scale', (tester) async {
        await scene(
          tester,
          m,
          t: 1,
          size: size,
          textScale: scale,
          safe: const EdgeInsets.only(top: 24, bottom: 16),
          shot:
              '${name}_${size.width.toInt()}x${size.height.toInt()}'
              '_text$scale',
        );
        final button = tester.getRect(
          find.text(SigMilestoneScene.copyOf(m).action),
        );
        expect(button.bottom, lessThanOrEqualTo(size.height - 16));
      });
    }
  }
}
