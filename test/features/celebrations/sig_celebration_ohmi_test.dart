import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/app/art/art_rasters.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/features/celebrations/sig_celebration_card.dart';
import 'package:snap_circuit/features/celebrations/sig_celebration_ohmi.dart';
import 'package:snap_circuit/features/events/crate_layers.dart';
import 'package:snap_circuit/features/events/sig_crate_layered.dart';
import 'package:snap_circuit/game/events/energy_crate.dart';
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

  Future<void> shoot(WidgetTester tester, GlobalKey key, String name) async {
    if (out.isEmpty) return;
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    await tester.runAsync(() async {
      final img = await boundary.toImage(pixelRatio: 2);
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      img.dispose();
      final file = File('$out/$name.png')..createSync(recursive: true);
      await file.writeAsBytes(png!.buffer.asUint8List());
    });
  }

  Widget card(GlobalKey key, SignaturePalette p, Milestone m) => MaterialApp(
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
              onContinue: () {},
            ),
          ),
        ),
      ),
    ),
  );

  testWidgets('the crate opening uses the layered crate art', (tester) async {
    await tester.runAsync(loadArtRasters);
    addTearDown(resetArt);
    for (final art in CrateArt.values) {
      expect(crateRasters.of(art), isNotNull, reason: art.name);
    }
    final key = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Material(
          color: SignaturePalette.light.backgroundTop,
          child: Center(
            child: RepaintBoundary(
              key: key,
              child: Padding(
                padding: const EdgeInsets.all(30),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final tier in CrateTier.values)
                      for (final open in const [0.0, 1.0])
                        SigCrateLayered(
                          layers: CrateLayers.of(tier),
                          width: 90,
                          colour: SignaturePalette.light.accent,
                          hot: SignaturePalette.light.core,
                          open: open,
                          light: open,
                        ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.runAsync(() async {
      for (final tier in CrateTier.values) {
        final l = CrateLayers.of(tier);
        for (final image in [l.base, l.lid]) {
          await precacheImage(image, tester.element(find.byType(Row)));
        }
      }
    });
    await tester.pump();
    expect(tester.takeException(), isNull);
    await shoot(tester, key, 'crate_opening_light');
  });

  testWidgets('every collectable device unlock shows its illustration', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(393, 851) * 2;
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.runAsync(loadArtRasters);
    addTearDown(resetArt);
    final all = DeviceModel.collectable;
    expect(all, hasLength(30));
    for (final (i, d) in all.indexed) {
      // The production art for this device is loaded, so the reveal
      // draws the illustration (powered at t = 1), not the code icon.
      expect(deviceRasters.of(d), isNotNull, reason: d.name);
      final key = GlobalKey();
      await tester.pumpWidget(
        card(
          key,
          SignaturePalette.light,
          DeviceMilestone(device: d, collected: i + 1, total: all.length),
        ),
      );
      await pumpFrames(tester);
      expect(tester.takeException(), isNull, reason: d.name);
      expect(find.text(d.label.toUpperCase()), findsOneWidget);
      await shoot(
        tester,
        key,
        'devices/unlock_${(i + 1).toString().padLeft(2, '0')}_${d.name}',
      );
    }
  });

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
        // The art loads at launch in the app, before any celebration.
        await tester.runAsync(loadArtRasters);
        addTearDown(resetArt);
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

void resetArt() {
  deviceRasters.reset();
  boosterRasters.reset();
  crateRasters.reset();
  worldRasters.reset();
  trophyRasters.reset();
  iconRasters.reset();
}
