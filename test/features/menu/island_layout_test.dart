import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/features/menu/island/island_layout.dart';
import 'package:snap_circuit/game/progression/progress_state.dart';
import 'package:snap_circuit/game/progression/progress_view.dart';

import '../../helpers/pump_app.dart';

IslandProgress _at(int completed) =>
    IslandProgress(completed: completed, world: 0, worldCharge: 0);

void main() {
  group('Home island progression (Phase 18.2)', () {
    test('a new player sees the bare island and the first goal', () {
      final p = _at(0);
      expect(p.built, isEmpty);
      expect(p.next, IslandProp.solar);
    });

    test('buildings appear at their completed-level milestones', () {
      expect(_at(24).built, isEmpty);
      expect(_at(25).built, [IslandProp.solar]);
      expect(
        _at(100).built,
        containsAll([IslandProp.solar, IslandProp.turbine]),
      );
      expect(_at(499).built, hasLength(3));
      expect(_at(500).built, hasLength(4));
      expect(_at(500).next, IslandProp.fusion);
    });

    test('a later building replaces the earlier one on the same pad', () {
      final late = _at(3000).built;
      expect(late, hasLength(4));
      expect(late, containsAll([IslandProp.fusion, IslandProp.spire]));
      expect(late, isNot(contains(IslandProp.solar)));
      expect(late, isNot(contains(IslandProp.dish)));
      expect(_at(3000).next, isNull);
      final pads = {for (final prop in late) prop.pad};
      expect(pads, hasLength(4), reason: 'one building per pad');
    });

    test('reads real progress: completed levels and the current world', () {
      final view = ProgressView.of(
        ProgressState(
          unlockedLevel: 31,
          bestStars: {
            for (var n = 1; n <= 30; n++) 'c${n.toString().padLeft(3, '0')}': 2,
          },
        ),
        bundledCampaign(),
      );
      final p = IslandProgress.of(view);
      expect(p.completed, 30);
      expect(p.world, 0);
      expect(p.worldCharge, greaterThan(0));
      expect(p.built, [IslandProp.solar]);
    });

    test('pad anchors stay inside the island artwork', () {
      for (final pad in IslandPad.values) {
        expect(pad.centre.dx, inInclusiveRange(0.1, 0.9));
        expect(pad.centre.dy, inInclusiveRange(0.1, 0.6));
      }
    });
  });
}
