import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/shared/signature/sig_mascot.dart';
import 'package:snap_circuit/shared/signature/sig_mascot_emote.dart';
import 'package:snap_circuit/shared/signature/sig_mascot_eyes.dart';
import 'package:snap_circuit/shared/signature/sig_ohmi_actor.dart';

import '../helpers/render_png.dart';

/// Phase 18C Part 2 §9 and Phase 18D §7: Ohmi's expressions follow each
/// act; Home's Ohmi dozes when left alone and wakes with a start.
void main() {
  test('each act shows its expression', () {
    expect(SigOhmiActor.emoteOf(OhmiAct.discover), MascotEmote.surprised);
    expect(SigOhmiActor.emoteOf(OhmiAct.operate), MascotEmote.focused);
    expect(SigOhmiActor.emoteOf(OhmiAct.think), MascotEmote.thinking);
    expect(SigOhmiActor.emoteOf(OhmiAct.sad), MascotEmote.sad);
    expect(SigOhmiActor.emoteOf(OhmiAct.celebrate), MascotEmote.starstruck);
    expect(SigOhmiActor.emoteOf(OhmiAct.proud), MascotEmote.proud);
    expect(SigOhmiActor.emoteOf(OhmiAct.idle), MascotEmote.happy);
    expect(SigOhmiActor.emoteOf(OhmiAct.sleepy), MascotEmote.sleepy);
    expect(SigOhmiActor.emoteOf(OhmiAct.encourage), MascotEmote.encouraging);
  });

  test('every act keeps an approved pose (no invented body art)', () {
    for (final act in OhmiAct.values) {
      expect(MascotPose.values, contains(SigOhmiActor.poseOf(act)));
    }
  });

  testWidgets('Home Ohmi dozes off, and a tap startles it awake', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: SigMascot(
            height: 160,
            drowsyAfter: const Duration(seconds: 3),
            onTap: () {},
          ),
        ),
      ),
    );
    await decodeAll(tester, find.byType(SigMascot), [
      for (final pose in MascotPose.values) ArtAssets.mascotImage(pose),
    ]);
    MascotEmote emote() => tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((c) => c.painter)
        .whereType<MascotEyePainter>()
        .single
        .emote;
    await tester.pump(const Duration(seconds: 1));
    expect(emote(), MascotEmote.happy);
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(emote(), MascotEmote.sleepy);
    await tester.tap(find.byType(SigMascot));
    await tester.pump(const Duration(milliseconds: 100));
    expect(emote(), MascotEmote.surprised);
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(emote(), MascotEmote.happy);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('every act renders on the approved poses', (tester) async {
    tester.view.physicalSize = const Size(1500, 130);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final shot = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: shot,
        child: ColoredBox(
          color: SignaturePalette.darkMode.backgroundTop,
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Wrap(
              children: [
                for (final act in OhmiAct.values)
                  SigOhmiActor(act: act, height: 110, time: 0.4, still: true),
              ],
            ),
          ),
        ),
      ),
    );
    await decodeAll(tester, find.byType(SigOhmiActor), [
      for (final pose in MascotPose.values) ArtAssets.mascotImage(pose),
    ]);
    await tester.pump();
    await capturePng(tester, shot, '75_ohmi/acts');
    expect(tester.takeException(), isNull);
  });
}
