import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/features/celebrations/celebration_timeline.dart';
import 'package:snap_circuit/features/celebrations/discovery_lab_painter.dart';
import 'package:snap_circuit/features/celebrations/sig_discovery_lab.dart';
import 'package:snap_circuit/features/rewards/scene_frame.dart';
import 'package:snap_circuit/game/circuit/receiver.dart';
import 'package:snap_circuit/game/milestones/milestone.dart';
import 'package:snap_circuit/game/progression/device_roster.dart';
import 'package:snap_circuit/shared/signature/sig_ohmi_actor.dart';

import '../../helpers/real_fonts.dart';
import '../../helpers/render_png.dart';

final GlobalKey _shot = GlobalKey();

/// Phase 18C: the Device Discovery Lab.
void main() {
  setUpAll(loadRealFonts);

  Future<_Taps> lab(
    WidgetTester tester,
    DeviceModel device, {
    required double t,
    Size size = const Size(360, 740),
    String? shot,
  }) async {
    tester.view.physicalSize = size * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final taps = _Taps();
    await tester.pumpWidget(
      RepaintBoundary(
        key: _shot,
        child: MaterialApp(
          home: SigDiscoveryLab(
            milestone: DeviceMilestone(device: device, collected: 4, total: 30),
            t: t,
            time: t * 2.6,
            position: '1 OF 2',
            onContinue: () => taps.go++,
            onViewCollection: () => taps.view++,
          ),
        ),
      ),
    );
    await decodeAll(tester, find.byType(SigDiscoveryLab), [
      SceneBackdrop.image('discovery_lab'),
      for (final pose in MascotPose.values) ArtAssets.mascotImage(pose),
    ]);
    await tester.pump();
    if (shot != null) await capturePng(tester, _shot, '30_lab/$shot');
    return taps;
  }

  test('each device shows its own kind of activation', () {
    expect(labStyleOf(DeviceModel.lamp), DeviceKind.lamp);
    expect(labStyleOf(DeviceModel.industrialFan), DeviceKind.fan);
    expect(labStyleOf(DeviceModel.advancedRobot), DeviceKind.robot);
    expect(labStyleOf(DeviceModel.generator), DeviceKind.battery);
    expect(labStyleOf(DeviceModel.windTurbine), DeviceKind.fan);
    expect(labStyleOf(DeviceModel.holoSign), DeviceKind.lamp);
  });

  test('Ohmi watches, throws the switch, discovers, then is proud', () {
    expect(SigDiscoveryLab.actAt(0), OhmiAct.watch);
    expect(SigDiscoveryLab.actAt(0.3), OhmiAct.operate);
    expect(SigDiscoveryLab.actAt(CelebrationTimeline.ignite), OhmiAct.discover);
    expect(SigDiscoveryLab.actAt(1), OhmiAct.proud);
  });

  testWidgets('the name and actions wait for the device to switch on', (
    tester,
  ) async {
    final taps = await lab(
      tester,
      DeviceModel.lamp,
      t: 0.3,
      shot: 'lamp_charging',
    );
    expect(find.text('NEW DEVICE DISCOVERED'), findsOneWidget);
    expect(find.text('1 OF 2'), findsOneWidget);
    // Before ignition the buttons ignore taps.
    await tester.tap(find.text('CONTINUE'), warnIfMissed: false);
    expect(taps.go, 0);
  });

  for (final (device, name) in const [
    (DeviceModel.lamp, 'lamp'),
    (DeviceModel.fan, 'fan'),
    (DeviceModel.robot, 'robot'),
    (DeviceModel.generator, 'generator'),
  ]) {
    testWidgets('$name is discovered with its collection progress', (
      tester,
    ) async {
      await lab(tester, device, t: 0.56, shot: '${name}_ignite');
      await lab(tester, device, t: 1, shot: '${name}_on');
      expect(tester.takeException(), isNull);
      expect(find.text(device.label.toUpperCase()), findsOneWidget);
      expect(find.text('DEVICE COLLECTION · 4 / 30'), findsOneWidget);
    });
  }

  for (final size in const [Size(320, 568), Size(412, 915)]) {
    testWidgets('fits ${size.width.toInt()} wide', (tester) async {
      await lab(
        tester,
        DeviceModel.maintenanceMech,
        t: 1,
        size: size,
        shot: 'fit_${size.width.toInt()}',
      );
      expect(tester.takeException(), isNull);
      final name = tester.getRect(find.text('MAINTENANCE MECH'));
      final go = tester.getRect(find.text('CONTINUE'));
      expect(name.bottom, lessThan(go.top));
      expect(go.bottom, lessThanOrEqualTo(size.height));
    });
  }

  testWidgets('continue and view collection answer once shown', (tester) async {
    final taps = await lab(tester, DeviceModel.lamp, t: 1);
    await tester.tap(find.text('CONTINUE'));
    await tester.tap(find.text('VIEW COLLECTION'));
    expect((taps.go, taps.view), (1, 1));
  });
}

class _Taps {
  int go = 0;
  int view = 0;
}
