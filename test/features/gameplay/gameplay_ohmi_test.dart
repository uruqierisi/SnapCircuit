import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/features/gameplay/sig_gameplay_ohmi.dart';
import 'package:snap_circuit/game/board/board_scene.dart';
import 'package:snap_circuit/game/board/sig_board_game.dart';
import 'package:snap_circuit/game/circuit/direction.dart';
import 'package:snap_circuit/game/feel/ohmi_mood.dart';
import 'package:snap_circuit/shared/signature/sig_mascot.dart';
import 'package:snap_circuit/shared/signature/sig_mascot_emote.dart';

import '../../game/board/board_fixtures.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/sig_app.dart';

/// Phase 18F §13: Ohmi beside play never covers the board or a device.
void main() {
  test('Ohmi stands clear of every board assembly, or not at all', () {
    var shown = 0;
    for (final n in [1, 5, 13, 21, 45, 52, 72, 95, 100]) {
      final scene = PuzzleScene(sessionFor(n).puzzle, campaignLevel: n);
      for (final area in const [
        Size(320, 330),
        Size(360, 480),
        Size(390, 560),
        Size(412, 620),
      ]) {
        final place = SigGameplayOhmi.placeFor(scene, area);
        if (place == null) continue;
        shown++;
        final assembly = SigBoardGame.layoutFor(
          scene,
          area.width,
          area.height,
        ).assembly;
        expect(place.overlaps(assembly), isFalse, reason: 'level $n $area');
        expect(
          (Offset.zero & area).contains(place.bottomRight - const Offset(1, 1)),
          isTrue,
        );
        expect(place.height, inInclusiveRange(52 - 1e-6, 84 + 1e-6));
      }
    }
    // On roomy phones Ohmi does appear for most boards.
    expect(shown, greaterThan(10));
  });

  test('Ohmi takes the free spot farthest from bottom-edge devices '
      '(Phase 18F.1 §10.2)', () {
    var checked = 0;
    for (var n = 1; n <= 100; n++) {
      final scene = PuzzleScene(sessionFor(n).puzzle, campaignLevel: n);
      for (final area in const [Size(360, 480), Size(412, 620)]) {
        final place = SigGameplayOhmi.placeFor(scene, area);
        if (place == null) continue;
        final layout = SigBoardGame.layoutFor(scene, area.width, area.height);
        final south = [
          for (final a in [
            for (final s in scene.puzzle.sources) s.anchor,
            for (final r in scene.puzzle.receivers) r.anchor,
          ])
            if (a.side == Direction.south) layout.deviceRect(a),
        ];
        if (south.isEmpty) continue;
        checked++;
        double gapTo(Rect ohmi) => south
            .map((d) => (d.center.dx - ohmi.center.dx).abs())
            .reduce(math.min);
        // No corner or edge spot is farther from the devices.
        final best =
            [
              layout.assembly.left,
              layout.assembly.right - place.width,
              SigGameplayOhmi.clearance,
              area.width - place.width - SigGameplayOhmi.clearance,
            ].map((x) {
              // Spots stay on screen, as in the placement.
              final maxLeft =
                  area.width - place.width - SigGameplayOhmi.clearance;
              final on = x.clamp(SigGameplayOhmi.clearance, maxLeft).toDouble();
              return gapTo(Rect.fromLTWH(on, place.top, place.width, 1));
            });
        expect(
          gapTo(place),
          greaterThanOrEqualTo(best.reduce(math.max) - 1),
          reason: 'level $n $area',
        );
      }
    }
    expect(checked, greaterThan(20));
  });

  test('each mood has its own look', () {
    final looks = {for (final m in OhmiMood.values) SigGameplayOhmi.lookOf(m)};
    expect(looks, hasLength(OhmiMood.values.length));
    expect(SigGameplayOhmi.lookOf(OhmiMood.worried).pose, MascotPose.worried);
  });

  testWidgets('in play Ohmi thinks after stillness and worries when moves '
      'run low', (tester) async {
    await bootToGame(
      tester,
      size: const Size(412, 915),
      saves: seededSaves(
        13,
        bestStars: {for (var n = 1; n < 13; n++) 'c${'$n'.padLeft(3, '0')}': 2},
      ),
    );
    Finder ohmi() => find.descendant(
      of: find.byType(SigGameplayOhmi),
      matching: find.byType(SigMascot),
    );
    expect(ohmi(), findsOneWidget);
    // While the look holds, every frame reuses the same widget (no
    // per-frame rebuild of the mascot).
    final first = tester.widget<SigMascot>(ohmi());
    await pumpFrames(tester, total: const Duration(milliseconds: 500));
    expect(identical(tester.widget<SigMascot>(ohmi()), first), isTrue);
    await pumpFrames(tester, total: const Duration(seconds: 9));
    expect(tester.widget<SigMascot>(ohmi()).emote, MascotEmote.thinking);
    // Spend moves on a tile that is not part of the solution.
    final s = active(tester);
    final cell = spinnable(s, avoid: witnessTaps(s, 13).toSet());
    final low = OhmiState.lowMoves(s.moveBudget);
    for (var i = 0; i < s.moveBudget - low; i++) {
      await tapCell(tester, cell);
    }
    await pumpFrames(tester, total: const Duration(seconds: 2));
    expect(tester.widget<SigMascot>(ohmi()).pose, MascotPose.worried);
  });
}
