import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/shared/signature/sig_mascot.dart';
import 'package:snap_circuit/shared/signature/sig_mascot_emote.dart';

import '../../helpers/render_png.dart';

/// Phase 18F.1 §10.3: Ohmi is relieved after a CLUTCH win. On the
/// cheering pose every emote but STARSTRUCK used to paint the same happy
/// face, so CLUTCH had no reaction of its own; RELIEVED must look
/// different from PROUD on every pose.
void main() {
  Future<Uint8List> paint(
    WidgetTester tester,
    MascotPose pose,
    MascotEmote emote,
  ) async {
    final key = GlobalKey();
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: RepaintBoundary(
            key: key,
            child: SigMascot(
              height: 160,
              pose: pose,
              emote: emote,
              still: true,
            ),
          ),
        ),
      ),
    );
    await decodeAll(tester, find.byType(SigMascot), [
      ArtAssets.mascotImage(pose),
    ]);
    // The eyes appear with the body: let the image stream deliver it.
    for (var i = 0; i < 3; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump();
    }
    expect(find.byType(CustomPaint), findsWidgets, reason: 'decoded');
    await capturePng(tester, key, 'mascot_${pose.name}_${emote.name}');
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

  for (final pose in MascotPose.values) {
    testWidgets('relieved has its own face on the ${pose.name} pose', (
      tester,
    ) async {
      final relieved = await paint(tester, pose, MascotEmote.relieved);
      final proud = await paint(tester, pose, MascotEmote.proud);
      expect(relieved.length, proud.length);
      var differing = 0;
      for (var i = 0; i < relieved.length; i += 4) {
        if (relieved[i] != proud[i] || relieved[i + 3] != proud[i + 3]) {
          differing++;
        }
      }
      expect(differing, greaterThan(40), reason: 'pixels differing');
    });
  }
}
