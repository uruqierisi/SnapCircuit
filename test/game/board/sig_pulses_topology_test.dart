import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/design_lab/board/lab_scene.dart';
import 'package:snap_circuit/game/board/sig_board_game.dart';
import 'package:snap_circuit/game/board/sig_layout.dart';
import 'package:snap_circuit/game/board/sig_pulses.dart';
import 'package:snap_circuit/game/board/sig_tile_art.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';
import 'package:snap_circuit/game/levels/campaign_segment.dart';
import 'package:snap_circuit/game/levels/campaign_structure.dart';
import 'package:snap_circuit/game/levels/level_definition.dart';

import '../../helpers/pump_app.dart';

/// The port of [cell] nearest [point] (a leg starts on a port).
Direction _side(SigLayout l, GridPosition cell, Offset point) {
  final c = l.tileRect(cell).center;
  var best = Direction.north;
  var bestD = double.infinity;
  for (final d in Direction.values) {
    final dist = (c + SigTileArt.offset(d) * (l.tile / 2) - point).distance;
    if (dist < bestD) {
      bestD = dist;
      best = d;
    }
  }
  return best;
}

/// Phase 18D Part 2 gap audit (§8): pulses through T and 4-way junctions
/// and around loops, on the solved boards of the first 300 campaign
/// levels and of levels whose solution powers a loop.
void main() {
  var branches = 0;
  var meetings = 0;
  var loopLevels = 0;
  final violations = <String>[];

  setUpAll(() {
    // The first 300 levels, plus campaign levels with a powered loop
    // (found by scanning all 6,000 solved boards).
    const loops = [413, 945, 1147];
    final segments = {
      for (final n in [...loops, 300]) CampaignStructure.segmentOf(n),
    }..remove(1);
    final levels = <LevelDefinition>[
      ...bundledCampaign().levels,
      for (final sg in segments)
        ...CampaignSegment.parse(
          File(CampaignSegment.assetPath(sg)).readAsStringSync(),
          segment: sg,
        ).levels,
    ].where((d) => d.number <= 300 || loops.contains(d.number));
    for (final def in levels) {
      final start = LabScene.start(def);
      final before = start.afterSolutionTaps(-1);
      final s = before.tap(before.solutionTaps().last);
      final l = SigBoardGame.layoutFor(s, 393, 600);
      final a = s.analysis;
      final legs = SigPulses.build(s, l);
      var met = false;
      for (final leg in legs) {
        final depth = a.flowDepthAt(leg.cell);
        if (depth == null) {
          violations.add('${def.number}: pulse on unpowered ${leg.cell}');
          continue;
        }
        final into = _side(l, leg.cell, leg.points.first);
        final behind = s.board.connects(leg.cell, into)
            ? a.flowDepthAt(leg.cell.step(into))
            : null;
        if (behind != null && behind != depth - 1) {
          violations.add('${def.number}: ${leg.cell} enters from $behind');
        }
        final centre = l.tileRect(leg.cell).center;
        final toCentre = (leg.points.last - centre).distance < l.tile * 0.2;
        if (toCentre) {
          met = true;
          continue;
        }
        final out = _side(l, leg.cell, leg.points.last);
        final ahead = s.board.connects(leg.cell, out)
            ? a.flowDepthAt(leg.cell.step(out))
            : null;
        if (ahead != null && ahead != depth + 1) {
          violations.add('${def.number}: ${leg.cell} leaves to $ahead');
        }
      }
      if (met) loopLevels++;
      for (final pos in s.board.positions) {
        final mine = legs.where((e) => e.cell == pos);
        final outs = {for (final e in mine) _side(l, pos, e.points.last)};
        if (outs.length > 1) branches++;
        final centre = l.tileRect(pos).center;
        final meet = mine.where(
          (e) => (e.points.last - centre).distance < l.tile * 0.2,
        );
        if (meet.length >= 2) meetings++;
      }
    }
  });

  test('pulses only run downstream, never back or along a loop link', () {
    expect(violations, isEmpty);
  });

  test('T and 4-way junctions split the pulse', () {
    expect(branches, greaterThan(10));
  });

  test('around a loop the two pulses meet in the middle of a tile', () {
    expect(meetings, greaterThan(0));
    expect(loopLevels, greaterThan(0));
  });

  test('a meeting leg is the first half of the track', () {
    final route = [
      Offset.zero,
      const Offset(10, 0),
      const Offset(10, 10),
      const Offset(20, 10),
    ];
    final half = SigPulses.meeting(route);
    expect(half.first, Offset.zero);
    expect(half.last, const Offset(10, 5));
    expect(SigLeg(const GridPosition(0, 0), half, 0, 0).length, 15);
  });
}
