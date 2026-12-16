import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/features/celebrations/sig_celebration_card.dart';
import 'package:snap_circuit/features/celebrations/sig_celebration_ohmi.dart';
import 'package:snap_circuit/game/milestones/milestone.dart';
import 'package:snap_circuit/game/progression/device_roster.dart';
import 'package:snap_circuit/shared/signature/sig_mascot.dart';
import 'package:snap_circuit/shared/signature/sig_mascot_emote.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/real_fonts.dart';

/// Ohmi reacts to each milestone (Phase 18.11). With
/// `--dart-define=CELEBRATE_OUT=<dir>` the cards are written as PNGs.
void main() {
  const out = String.fromEnvironment('CELEBRATE_OUT');
  setUpAll(loadRealFonts);

  const device = DeviceMilestone(
    device: DeviceModel.fan,
    collected: 4,
    total: 30,
  );
  const sector = ZoneMilestone(sector: 1, featured: DeviceModel.fan);
  const world = WorldMilestone(world: 1, worlds: 20);

  test('Ohmi is happier the bigger the milestone', () {
    expect(SigCelebrationOhmi.emoteOf(device), MascotEmote.happy);
    expect(SigCelebrationOhmi.emoteOf(sector), MascotEmote.proud);
    expect(SigCelebrationOhmi.emoteOf(world), MascotEmote.starstruck);
  });

  for (final (name, m) in const <(String, Milestone)>[
    ('device', device),
    ('sector', sector),
    ('world', world),
  ]) {
    for (final p in const [SignaturePalette.light, SignaturePalette.darkMode]) {
      final theme = p.dark ? 'dark' : 'light';
      testWidgets('the $name card shows Ohmi cheering ($theme)', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(393, 851) * 2;
        tester.view.devicePixelRatio = 2;
        addTearDown(tester.view.reset);
        final key = GlobalKey();
        var continued = 0;
        await tester.pumpWidget(
          MaterialApp(
            debugShowCheckedModeBanner: false,
            home: RepaintBoundary(
              key: key,
              child: Material(
                color: p.backgroundTop,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: SigCelebrationCard(
                      palette: p,
                      milestone: m,
                      t: 1,
                      time: 1,
                      still: true,
                      onContinue: () => continued++,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.runAsync(() async {
          await precacheImage(
            ArtAssets.mascotImage(MascotPose.cheer),
            tester.element(find.byType(SigCelebrationCard)),
          );
        });
        await pumpFrames(tester);
        expect(tester.takeException(), isNull);
        final ohmi = tester.widget<SigMascot>(find.byType(SigMascot));
        expect(ohmi.emote, SigCelebrationOhmi.emoteOf(m));
        // Ohmi never takes the card's taps.
        await tester.tap(find.byType(SigCelebrationOhmi), warnIfMissed: false);
        final button = find.textContaining(RegExp('CONTINUE|ENTER|BEGIN|VIEW'));
        await tester.tap(button.last);
        expect(continued, 1, reason: 'the action still works under Ohmi');
        if (out.isEmpty) return;
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        await tester.runAsync(() async {
          final img = await boundary.toImage(pixelRatio: 2);
          final png = await img.toByteData(format: ui.ImageByteFormat.png);
          img.dispose();
          final file = File('$out/celebrate_${name}_$theme.png')
            ..createSync(recursive: true);
          await file.writeAsBytes(png!.buffer.asUint8List());
        });
      });
    }
  }
}
