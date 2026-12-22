import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/features/menu/island/island_effects.dart';
import 'package:snap_circuit/features/menu/island/island_layout.dart';
import 'package:snap_circuit/features/menu/island/island_power.dart';
import 'package:snap_circuit/features/menu/island/island_shade.dart';
import 'package:snap_circuit/features/menu/island/world_spots.dart';
import 'package:snap_circuit/game/levels/campaign_structure.dart';
import 'package:snap_circuit/game/progression/world_power.dart';

void main() {
  test('lamps and rim bars come on with their milestones', () {
    bool lamp(int cleared, int i) =>
        IslandPowerPainter.lampLit(WorldPower(cleared), i);
    bool rim(int cleared, int i) =>
        IslandPowerPainter.rimLit(WorldPower(cleared), i);
    expect([for (var i = 0; i < 4; i++) lamp(2, i)], everyElement(isFalse));
    expect(
      [for (var i = 0; i < 4; i++) lamp(3, i)],
      [false, false, true, true],
    );
    expect([for (var i = 0; i < 4; i++) lamp(10, i)], everyElement(isTrue));
    expect([for (var i = 0; i < 5; i++) rim(14, i)], everyElement(isFalse));
    expect(
      [for (var i = 0; i < 5; i++) rim(15, i)],
      [true, true, false, false, false],
    );
    expect([for (var i = 0; i < 5; i++) rim(20, i)], everyElement(isTrue));
  });

  test('every spot lies on the island artwork', () {
    final bounds = Offset.zero & const Size(1, 1);
    for (final pad in IslandPowerSpots.pads) {
      expect(pad, hasLength(4));
      for (final c in pad) {
        expect(bounds.contains(c), isTrue);
      }
    }
    expect(IslandPowerSpots.rimHalf, hasLength(IslandSpots.rimLights.length));
    expect(bounds.contains(IslandPowerSpots.emblem), isTrue);
  });

  test('the first milestone lights the plaza rim around Ohmi', () {
    // Ohmi stands on the emblem (Phase 18F.1 §14), so the rim around him
    // is what the player sees at level 1.
    const rim = IslandPowerSpots.plazaRim;
    expect(rim.contains(IslandPowerSpots.emblem), isTrue);
    expect(rim.center.dx, closeTo(IslandSpots.mascotFeet.dx, 0.02));
    expect(rim.top, lessThan(IslandSpots.mascotFeet.dy));
    expect(rim.bottom, greaterThanOrEqualTo(IslandSpots.mascotFeet.dy));
    expect(rim.width, greaterThan(IslandSpots.mascotHeight));
  });

  test('a pad that gains a building drops its planned outline', () {
    // The outline is static: the shade layer draws it, not the animated one.
    IslandShadePainter painter(Set<IslandPad> occupied) =>
        IslandShadePainter(power: const WorldPower(30), occupied: occupied);
    expect(
      painter(const {IslandPad.frontLeft}).shouldRepaint(painter(const {})),
      isTrue,
    );
    expect(
      painter(const {IslandPad.frontLeft})
          .shouldRepaint(painter(const {IslandPad.frontLeft})),
      isFalse,
    );
    expect(IslandPowerSpots.pads, hasLength(IslandPad.values.length));
  });

  test('the island paints at every milestone, day and night', () {
    final time = ValueNotifier(1.3);
    addTearDown(time.dispose);
    for (final m in [0, ...WorldPower.milestones.map((m) => m.levels)]) {
      for (final night in [false, true]) {
        final recorder = ui.PictureRecorder();
        final canvas = Canvas(recorder);
        final power = WorldPower(m);
        IslandPowerPainter(
          time: time,
          power: power,
          night: night,
        ).paint(canvas, const Size(393, 393));
        IslandEffectsPainter(
          time: time,
          charge: m / 500,
          night: night,
          power: power,
        ).paint(canvas, const Size(393, 393));
        recorder.endRecording().dispose();
      }
    }
    final a = IslandPowerPainter(
      time: time,
      power: const WorldPower(4),
      night: false,
    );
    expect(
      a.shouldRepaint(
        IslandPowerPainter(
          time: time,
          power: const WorldPower(5),
          night: false,
        ),
      ),
      isTrue,
    );
  });

  test('every world has its own five landmarks on its artwork', () {
    expect(WorldSpots.byWorld, hasLength(CampaignStructure.worlds));
    final bounds = Offset.zero & const Size(1, 1);
    final layouts = <String>{};
    for (final spots in WorldSpots.byWorld) {
      expect(spots, hasLength(CampaignStructure.sectorsPerWorld));
      expect(spots.every(bounds.contains), isTrue);
      layouts.add(spots.join());
    }
    // No two worlds share one set of coordinates.
    expect(layouts, hasLength(CampaignStructure.worlds));
  });

  test('one landmark per restored sector of the current world', () {
    expect(WorldSpots.litCount(const WorldPower(99)), 0);
    expect(WorldSpots.litCount(const WorldPower(100)), 1);
    expect(WorldSpots.litCount(const WorldPower(450)), 4);
    expect(WorldSpots.litCount(const WorldPower(500)), 5);
    final time = ValueNotifier(0.5);
    addTearDown(time.dispose);
    for (var world = 0; world < CampaignStructure.worlds; world++) {
      final recorder = ui.PictureRecorder();
      WorldSpotsPainter(
        world: world,
        power: const WorldPower(500),
        time: time,
      ).paint(Canvas(recorder), const Size(86, 86));
      recorder.endRecording().dispose();
    }
  });
}
