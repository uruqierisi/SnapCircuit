import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/game/levels/level_prestige.dart';
import 'package:snap_circuit/shared/signature/sig_mascot.dart';
import 'package:snap_circuit/shared/signature/sig_mascot_emote.dart';
import 'package:snap_circuit/shared/signature/sig_victory.dart';
import 'package:snap_circuit/shared/signature/sig_victory_header.dart';
import 'package:snap_circuit/shared/signature/sig_victory_reward.dart';
import 'package:snap_circuit/shared/signature/sig_victory_style.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/real_fonts.dart';

/// The three victory treatments (Phase 18.11). With
/// `--dart-define=VICTORY_OUT=<dir>` each prestige and theme is also
/// written as a PNG (host rasteriser, a design aid, not device evidence).
void main() {
  const out = String.fromEnvironment('VICTORY_OUT');
  setUpAll(loadRealFonts);

  Widget panel(SignaturePalette p, LevelPrestige prestige, int level) =>
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          backgroundColor: p.backgroundBottom,
          body: Align(
            alignment: Alignment.bottomCenter,
            child: SigVictory(
              palette: p,
              t: 1,
              level: level,
              stars: 3,
              movesUsed: 21,
              moveBudget: 26,
              goals: const [],
              reward: 40,
              time: 1.3,
              prestige: prestige,
            ),
          ),
        ),
      );

  for (final p in const [SignaturePalette.light, SignaturePalette.darkMode]) {
    final theme = p.dark ? 'dark' : 'light';
    for (final (prestige, level) in const [
      (LevelPrestige.normal, 261),
      (LevelPrestige.hard, 268),
      (LevelPrestige.superHard, 269),
    ]) {
      testWidgets('${prestige.name} victory in $theme has its own treatment', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(411 * 2, 914 * 2);
        tester.view.devicePixelRatio = 2;
        addTearDown(tester.view.reset);
        final key = GlobalKey();
        await tester.pumpWidget(
          RepaintBoundary(key: key, child: panel(p, prestige, level)),
        );
        // Decode the panel's art so the render shows it.
        await tester.runAsync(() async {
          final context = tester.element(find.byType(SigVictory));
          for (final image in SigVictoryArt.images(prestige)) {
            await precacheImage(image, context);
          }
        });
        await pumpFrames(tester, total: const Duration(milliseconds: 600));
        expect(tester.takeException(), isNull);

        final ribbon = tester.widget<SigVictoryRibbon>(
          find.byType(SigVictoryRibbon),
        );
        expect(ribbon.title, prestige.title(level));
        expect(ribbon.art, prestige.ribbonArt);
        expect(find.bySemanticsLabel('3 of 3 stars'), findsOneWidget);
        final mascot = tester.widget<SigMascot>(find.byType(SigMascot));
        expect(mascot.emote, prestige.emote);
        expect(find.text('NEXT LEVEL'), findsOneWidget);

        if (out.isEmpty) return;
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        await tester.runAsync(() async {
          final img = await boundary.toImage(pixelRatio: 2);
          final png = await img.toByteData(format: ui.ImageByteFormat.png);
          img.dispose();
          final file = File('$out/victory_${prestige.name}_$theme.png')
            ..createSync(recursive: true);
          await file.writeAsBytes(png!.buffer.asUint8List());
        });
      });
    }
  }

  test('each prestige is distinct and keeps the level visible', () {
    final titles = {for (final p in LevelPrestige.values) p.title(268)};
    final arts = {for (final p in LevelPrestige.values) p.ribbonArt};
    final tones = {for (final p in LevelPrestige.values) p.tone.bright};
    expect((titles.length, arts.length, tones.length), (3, 3, 3));
    expect(LevelPrestige.normal.title(261), 'LEVEL 261 COMPLETE');
    expect(LevelPrestige.hard.title(268), 'HARD LEVEL COMPLETE');
    expect(LevelPrestige.hard.caption(268), 'LEVEL 268');
    expect(LevelPrestige.superHard.title(269), 'SUPER HARD LEVEL COMPLETE');
    expect(LevelPrestige.superHard.caption(269), 'LEVEL 269');
    expect(LevelPrestige.superHard.title(0), 'DAILY CHALLENGE COMPLETE');
    expect(LevelPrestige.normal.emote, MascotEmote.happy);
    expect(LevelPrestige.superHard.emote, MascotEmote.starstruck);
    expect(LevelPrestige.superHard.arcs, greaterThan(LevelPrestige.hard.arcs));
  });
}
