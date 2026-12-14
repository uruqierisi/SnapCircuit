import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/app/art/art_rasters.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/game/board/sig_device_art.dart';
import 'package:snap_circuit/game/boosters/booster_type.dart';
import 'package:snap_circuit/game/levels/campaign_structure.dart';
import 'package:snap_circuit/shared/signature/sig_booster_art.dart';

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
      addTearDown(deviceRasters.reset);
      addTearDown(boosterRasters.reset);
      addTearDown(crateRasters.reset);
      addTearDown(worldRasters.reset);
      addTearDown(trophyRasters.reset);
      addTearDown(iconRasters.reset);
      await tester.runAsync(loadArtRasters);
      expect(deviceRasters.isLoaded, isTrue);
      for (final d in DeviceModel.values) {
        final image = deviceRasters.of(d);
        expect(image, isNotNull, reason: d.name);
        expect(image!.width, deviceRasters.decodeSize);
      }
      expect(boosterRasters.isLoaded, isTrue);
      expect(crateRasters.isLoaded, isTrue);
      expect(worldRasters.isLoaded, isTrue);
      expect(trophyRasters.isLoaded, isTrue);
      expect(iconRasters.isLoaded, isTrue);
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
      for (final b in BoosterType.values) {
        SigBoosterArt.paint(canvas, SignaturePalette.light, b, active: 1);
      }
      recorder.endRecording().dispose();
    });
  });
}
