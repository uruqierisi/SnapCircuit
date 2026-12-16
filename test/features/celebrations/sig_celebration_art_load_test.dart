import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/app/art/art_rasters.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/features/celebrations/sig_celebration_overlay.dart';
import 'package:snap_circuit/game/milestones/milestone.dart';
import 'package:snap_circuit/game/progression/device_roster.dart';
import 'package:snap_circuit/services/audio/sig_feedback.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/real_fonts.dart';

/// Regression (Phase 18.11 owner review): a still celebration (reduced
/// motion) that opens before the launch-time illustrations have finished
/// loading must repaint with the illustration once they arrive, not keep
/// the code-drawn fallback icon.
void main() {
  setUpAll(loadRealFonts);
  tearDown(() {
    deviceRasters.reset();
    boosterRasters.reset();
    crateRasters.reset();
    worldRasters.reset();
    trophyRasters.reset();
    iconRasters.reset();
  });

  for (final (name, m) in const <(String, Milestone)>[
    (
      'device',
      DeviceMilestone(device: DeviceModel.fan, collected: 3, total: 30),
    ),
    ('world', WorldMilestone(world: 1, worlds: 20)),
  ]) {
    testWidgets('a still $name celebration repaints when the art arrives', (
      tester,
    ) async {
      final key = GlobalKey();
      await tester.pumpWidget(const MaterialApp(home: SizedBox()));
      await tester.runAsync(() async {
        await precacheImage(
          ArtAssets.mascotImage(MascotPose.cheer),
          tester.element(find.byType(SizedBox)),
        );
      });
      // The app starts loading at launch; the celebration opens first.
      final loading = loadArtRasters();
      expect(whenArtLoaded(), isNotNull);
      await tester.pumpWidget(
        MaterialApp(
          home: RepaintBoundary(
            key: key,
            child: SigCelebrationOverlay(
              palette: SignaturePalette.light,
              milestones: [m],
              still: true,
              feedback: const SigFeedbackSilent(),
              onExit: (_) {},
            ),
          ),
        ),
      );
      await pumpFrames(tester);
      expect(deviceRasters.isLoaded, isFalse, reason: 'still loading');
      final before = await _pixels(tester, key);

      await tester.runAsync(() => loading);
      expect(whenArtLoaded(), isNull);
      await pumpFrames(tester);
      final after = await _pixels(tester, key);
      expect(tester.takeException(), isNull);
      expect(_differs(before, after), isTrue, reason: 'repainted with art');
    });
  }
}

Future<Uint8List> _pixels(WidgetTester tester, GlobalKey key) async {
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  late Uint8List bytes;
  await tester.runAsync(() async {
    final img = await boundary.toImage();
    final data = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
    img.dispose();
    bytes = data!.buffer.asUint8List();
  });
  return bytes;
}

bool _differs(Uint8List a, Uint8List b) {
  var changed = 0;
  for (var i = 0; i < a.length; i += 4) {
    if (a[i] != b[i] || a[i + 1] != b[i + 1] || a[i + 2] != b[i + 2]) {
      changed++;
    }
  }
  return changed > 500;
}
