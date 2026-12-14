import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/app/art/device_rasters.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/game/board/sig_device_art.dart';
import 'package:snap_circuit/game/levels/campaign_structure.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Phase 18 illustrated assets', () {
    test('every referenced asset is bundled', () async {
      final names = [
        ArtAssets.skyDay,
        ArtAssets.skyNight,
        ArtAssets.island,
        for (final p in ['solar', 'turbine', 'lab', 'dish', 'fusion', 'spire'])
          ArtAssets.prop(p),
        for (final pose in MascotPose.values) ArtAssets.mascot(pose),
        for (final d in DeviceModel.values) ArtAssets.device(d),
        for (var w = 0; w < CampaignStructure.worlds; w++) ArtAssets.world(w),
        ArtAssets.worldLocked,
        ArtAssets.worldGate,
        ArtAssets.beacon,
        ArtAssets.signpost,
      ];
      for (final n in names) {
        final data = await rootBundle.load(n);
        expect(data.lengthInBytes, greaterThan(1000), reason: n);
      }
    });

    testWidgets('all device art decodes and draws through the board art', (
      tester,
    ) async {
      addTearDown(DeviceRasters.reset);
      await tester.runAsync(DeviceRasters.load);
      expect(DeviceRasters.isLoaded, isTrue);
      for (final d in DeviceModel.values) {
        final image = DeviceRasters.of(d);
        expect(image, isNotNull, reason: d.name);
        expect(image!.width, DeviceRasters.decodeSize);
      }
      // Off, powering on, faulted: the illustrated path paints cleanly.
      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder);
      for (final state in [
        const SigDeviceState(device: DeviceModel.fan, channel: 1),
        const SigDeviceState(
          device: DeviceModel.robot,
          channel: 2,
          lit: 1,
          since: 0.2,
        ),
        const SigDeviceState(
          device: DeviceModel.lamp,
          channel: 3,
          lit: 0.4,
          wrong: true,
        ),
      ]) {
        SigDeviceArt.draw(
          canvas,
          const ui.Offset(50, 50),
          30,
          state,
          SignaturePalette.light,
        );
      }
      recorder.endRecording().dispose();
    });
  });
}
