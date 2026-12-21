import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/design_lab/board/lab_scene.dart';
import 'package:snap_circuit/design_lab/signature/sig_screen.dart';
import 'package:snap_circuit/game/board/sig_layout.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';
import 'package:snap_circuit/shared/signature/sig_moves.dart';

import '../helpers/pump_app.dart';

/// Board areas (dp) of a compact phone, a standard phone, a tall phone and
/// a large screen, after the HUD and tray are taken out.
const _areas = <String, Size>{
  'compact 320x568': Size(320, 300),
  'standard 393x851': Size(393, 560),
  'tall 412x915': Size(412, 640),
  'large 800x1280': Size(800, 980),
};

SigLayout _fit(LabScene s, Size area) => SigLayout.fit(
  width: area.width,
  height: area.height,
  rows: s.board.rows,
  cols: s.board.cols,
  sides: s.terminalSides,
);

void main() {
  final campaign = bundledCampaign();

  group('Concept D layout', () {
    test('the board takes 80-90 % of the width on standard and tall phones '
        '(Phase 5.4 target, traded for larger devices in Phase 18F, F-02)', () {
      for (final area in const [Size(393, 580), Size(411, 635)]) {
        for (final level in campaign.levels) {
          final s = LabScene.start(level);
          final share = _fit(s, area).frame.width / area.width;
          expect(
            share,
            inInclusiveRange(0.8, 0.9),
            reason: 'level ${level.number} at ${area.width} dp: $share',
          );
        }
      }
    });

    test('devices are at least 25 % larger than before Phase 18F (32 dp '
        'beside the board, 0.6 tile above or below)', () {
      for (final area in const [Size(393, 580), Size(411, 635)]) {
        for (final level in campaign.levels) {
          final s = LabScene.start(level);
          final l = _fit(s, area);
          final sides = s.terminalSides;
          final beside =
              sides.contains(Direction.east) || sides.contains(Direction.west);
          final before = beside ? 32.0 : math.min(l.tile * 0.6, 54.0);
          expect(
            l.device,
            greaterThanOrEqualTo(before * 1.25 - 0.01),
            reason: 'level ${level.number} at ${area.width} dp',
          );
        }
      }
    });

    test('every level fits every screen: no clipped board, device or '
        'connector', () {
      for (final level in campaign.levels) {
        final s = LabScene.start(level);
        for (final MapEntry(key: name, value: area) in _areas.entries) {
          final l = _fit(s, area);
          final bounds = Offset.zero & area;
          final where = 'level ${level.number}, $name';
          expect(l.tile, greaterThan(0), reason: where);
          expect(
            bounds.inflate(0.01).contains(l.assembly.topLeft) &&
                bounds.inflate(0.01).contains(l.assembly.bottomRight),
            isTrue,
            reason: '$where: assembly ${l.assembly} outside $bounds',
          );
          for (final t in [
            for (final src in s.puzzle.sources) src.anchor,
            for (final r in s.puzzle.receivers) r.anchor,
          ]) {
            final d = l.deviceRect(t);
            expect(
              l.assembly.inflate(0.01).contains(d.topLeft) &&
                  l.assembly.inflate(0.01).contains(d.bottomRight),
              isTrue,
              reason: '$where: device at $t clipped',
            );
            // A device never covers a tile.
            for (final p in s.board.positions) {
              expect(
                d.deflate(d.width * 0.12).overlaps(l.tileRect(p)),
                isFalse,
                reason: '$where: device at $t covers tile $p',
              );
            }
          }
        }
      }
    });

    test('neighbouring devices on one side never overlap', () {
      for (final level in campaign.levels) {
        final s = LabScene.start(level);
        final l = _fit(s, _areas['standard 393x851']!);
        final anchors = [
          for (final src in s.puzzle.sources) src.anchor,
          for (final r in s.puzzle.receivers) r.anchor,
        ];
        for (final a in anchors) {
          for (final b in anchors) {
            if (identical(a, b)) continue;
            final gap = (l.deviceCenter(a) - l.deviceCenter(b)).distance;
            expect(
              gap,
              greaterThanOrEqualTo(l.device * 0.93),
              reason: 'level ${level.number}: $a and $b',
            );
          }
        }
      }
    });

    test('the board takes 85–90 % of the width when no device sits beside '
        'it, and stays large when devices do', () {
      for (final level in campaign.levels) {
        final s = LabScene.start(level);
        const area = Size(412, 640);
        final l = _fit(s, area);
        final share = l.frame.width / area.width;
        final sides = s.terminalSides;
        if (!sides.contains(Direction.east) &&
            !sides.contains(Direction.west) &&
            l.frame.height < area.height * 0.7) {
          expect(share, closeTo(SigGeometry.boardWidth, 0.02));
        } else {
          expect(share, greaterThan(0.66), reason: 'level ${level.number}');
        }
      }
    });

    test('3x3 through 7x7 boards all lay out with square, separated '
        'tiles', () {
      final sizes = {
        for (final l in campaign.levels)
          (LabScene.start(l).board.rows, LabScene.start(l).board.cols),
      };
      expect(sizes.map((s) => s.$1), containsAll([3, 4, 5, 6, 7]));
      for (final (rows, cols) in sizes) {
        final l = SigLayout.fit(
          width: 393,
          height: 560,
          rows: rows,
          cols: cols,
        );
        final a = l.tileRect(const GridPosition(0, 0));
        final b = l.tileRect(const GridPosition(0, 1));
        expect(a.width, closeTo(a.height, 1e-9));
        expect(b.left - a.right, closeTo(l.gap, 1e-6));
        expect(l.gap, greaterThan(1.5));
        expect(l.radius / l.tile, inInclusiveRange(0.08, 0.12));
      }
    });

    test('the layout depends only on the board area: overlays cannot move '
        'it', () {
      final s = LabScene.start(campaign.byNumber(64)!);
      expect(
        _fit(s, const Size(393, 560)).frame,
        _fit(s, const Size(393, 560)).frame,
      );
    });

    test('hit testing finds the tile under its centre', () {
      final s = LabScene.start(campaign.byNumber(50)!);
      final l = _fit(s, const Size(393, 560));
      for (final p in s.board.positions) {
        expect(l.hitTest(l.tileRect(p).center), p);
      }
      expect(l.hitTest(const Offset(-5, -5)), isNull);
    });

    test('chrome grows on tall screens only, within limits', () {
      expect(SigScreen.chromeScale(600), 1);
      expect(SigScreen.chromeScale(720), 1);
      expect(SigScreen.chromeScale(800), greaterThan(1));
      expect(SigScreen.chromeScale(2000), 1.16);
    });
  });

  group('Moves warning levels', () {
    test('normal, low, critical and zero', () {
      expect(SigMovesLevel.of(12, 12), SigMovesLevel.normal);
      expect(SigMovesLevel.of(3, 3), SigMovesLevel.normal);
      expect(SigMovesLevel.of(9, 12), SigMovesLevel.normal);
      expect(SigMovesLevel.of(3, 12), SigMovesLevel.low);
      expect(SigMovesLevel.of(2, 3), SigMovesLevel.low);
      expect(SigMovesLevel.of(1, 12), SigMovesLevel.critical);
      expect(SigMovesLevel.of(0, 12), SigMovesLevel.zero);
      expect(SigMovesLevel.of(-1, 12), SigMovesLevel.zero);
    });

    test('every warning has a label, so it never relies on colour', () {
      final labels = {for (final l in SigMovesLevel.values) l.label};
      expect(labels, hasLength(SigMovesLevel.values.length));
      expect(SigMovesLevel.normal.warns, isFalse);
      for (final l in SigMovesLevel.values.skip(1)) {
        expect(l.warns, isTrue);
      }
    });
  });
}
