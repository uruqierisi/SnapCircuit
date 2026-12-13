import 'dart:math' as math;

import 'package:flutter/painting.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/design_lab/board/lab_scene.dart';
import 'package:snap_circuit/design_lab/signature/sig_board_game.dart';
import 'package:snap_circuit/design_lab/signature/sig_board_painter.dart';
import 'package:snap_circuit/design_lab/signature/sig_pulses.dart';
import 'package:snap_circuit/design_lab/signature/sig_result_lift.dart';

import '../helpers/pump_app.dart';

void main() {
  final campaign = bundledCampaign();

  group('travelling pulses follow the engine', () {
    for (final n in const [1, 5, 20, 36, 64, 100]) {
      for (final solved in const [false, true]) {
        test('level $n ${solved ? 'solved' : 'start'}', () {
          final start = LabScene.start(campaign.byNumber(n)!);
          final before = start.afterSolutionTaps(-1);
          final s = solved ? before.tap(before.solutionTaps().last) : start;
          if (solved) expect(s.solved, isTrue);
          final l = SigBoardGame.layoutFor(s, 393, 600);
          final legs = SigPulses.build(s, l);
          for (final leg in legs) {
            // Only single-channel powered tiles carry a pulse, in the
            // channel the engine assigns.
            final channels = s.analysis.channelsAt(leg.cell);
            expect(channels, hasLength(1), reason: '${leg.cell}');
            expect(leg.channel, channels.first.value);
            // Each leg stays inside its own tile.
            final r = l.tileRect(leg.cell).inflate(0.5);
            for (final pt in leg.points) {
              expect(r.contains(pt), isTrue, reason: '${leg.cell} $pt');
            }
          }
          final lit = {
            for (final p in s.board.positions)
              if (s.analysis.channelsAt(p).length == 1) p,
          };
          expect(legs.map((e) => e.cell).toSet().difference(lit), isEmpty);
          if (solved) expect(legs, isNotEmpty);
        });
      }
    }

    test('a pulse is on a tile one beat at a time, in flow order', () {
      final beat = SigPulses.beat;
      expect(SigPulses.progress(0, 0), 0);
      expect(SigPulses.progress(0, beat * 0.5), closeTo(0.5, 1e-9));
      expect(SigPulses.progress(1, beat * 0.5), isNull);
      expect(SigPulses.progress(1, beat * 1.5), closeTo(0.5, 1e-9));
    });
  });

  group('rotation lands exactly on the engine orientation', () {
    test('rapid taps add up and land on the engine orientation', () {
      var s = LabScene.start(campaign.byNumber(20)!);
      final p = s.board.positions.firstWhere(
        (q) => s.board.tileAt(q).isRotatable,
      );
      final game = SigBoardGame(
        scene: s,
        palette: SignaturePalette.light,
        pixelRatio: 1,
      );
      final start = s.board.tileAt(p).orientation;
      // Three taps in the same frame queue exactly three quarter turns.
      for (var i = 0; i < 3; i++) {
        s = s.tap(p);
        game.show(s, turned: p);
      }
      expect(game.remainingAt(p), closeTo(3 * math.pi / 2, 1e-9));
      // A tap that lands mid-turn carries the undrawn angle forward.
      game.update(0.03);
      final left = game.remainingAt(p);
      expect(left, greaterThan(0));
      s = s.tap(p);
      game.show(s, turned: p);
      expect(game.remainingAt(p), closeTo(left + math.pi / 2, 1e-9));
      expect(s.board.tileAt(p).orientation, start);
      for (var i = 0; i < 60; i++) {
        game.update(1 / 60);
      }
      expect(game.remainingAt(p), 0);
      expect(game.still, isTrue);
    });

    test('reduced motion turns instantly', () {
      var s = LabScene.start(campaign.byNumber(20)!);
      final p = s.board.positions.firstWhere(
        (q) => s.board.tileAt(q).isRotatable,
      );
      final game = SigBoardGame(
        scene: s,
        palette: SignaturePalette.light,
        pixelRatio: 1,
        reducedMotion: true,
      );
      s = s.tap(p);
      game.show(s, turned: p);
      expect(game.remainingAt(p), 0);
      expect(game.still, isTrue);
    });

    test('a turn starts immediately and ends with nothing remaining', () {
      const from = 1.5707963267948966;
      expect(SigBoardPainter.remaining(from, 0), from);
      expect(SigBoardPainter.remaining(from, 0.25), lessThan(from * 0.6));
      expect(SigBoardPainter.remaining(from, 1), 0);
      expect(SigBoardPainter.remaining(from, 2), 0);
    });
  });

  group('result lift', () {
    const assembly = Rect.fromLTWH(10, 120, 370, 420);

    test('leaves a board alone when the panel clears it', () {
      expect(SigResultLift.target(assembly, 600), assembly);
    });

    test('moves the board above the panel, keeping its size if it can', () {
      final to = SigResultLift.target(assembly, 500);
      expect(to.bottom, lessThanOrEqualTo(500 - SigResultLift.gap + 1e-9));
      expect(to.size, assembly.size);
    });

    test('scales the board down only when the room is too short', () {
      final to = SigResultLift.target(assembly, 300);
      expect(to.top, greaterThanOrEqualTo(0));
      expect(to.bottom, closeTo(300 - SigResultLift.gap, 1e-9));
      expect(to.width / to.height, closeTo(370 / 420, 1e-9));
      expect(to.center.dx, closeTo(assembly.center.dx, 1e-9));
    });

    test('the transform maps the assembly onto its target', () {
      final to = SigResultLift.target(assembly, 300);
      final m = SigResultLift.transform(assembly, to, 1);
      final tl = MatrixUtils.transformPoint(m, assembly.topLeft);
      final br = MatrixUtils.transformPoint(m, assembly.bottomRight);
      expect(tl.dx, closeTo(to.left, 1e-6));
      expect(tl.dy, closeTo(to.top, 1e-6));
      expect(br.dx, closeTo(to.right, 1e-6));
      expect(br.dy, closeTo(to.bottom, 1e-6));
      expect(SigResultLift.transform(assembly, to, 0).isIdentity(), isTrue);
    });
  });
}
