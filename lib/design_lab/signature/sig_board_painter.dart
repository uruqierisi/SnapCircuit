import 'dart:math' as math;
import 'dart:ui';

import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/design_lab/board/lab_scene.dart';
import 'package:snap_circuit/design_lab/signature/sig_device_art.dart';
import 'package:snap_circuit/design_lab/signature/sig_effects.dart';
import 'package:snap_circuit/design_lab/signature/sig_energy.dart';
import 'package:snap_circuit/design_lab/signature/sig_layout.dart';
import 'package:snap_circuit/design_lab/signature/sig_pulses.dart';
import 'package:snap_circuit/design_lab/signature/sig_tile_art.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';

/// Per-frame animation inputs of the Concept D board.
final class SigFrame {
  const SigFrame({
    required this.now,
    this.turns = const {},
    this.shakes = const {},
    this.pressed = const {},
    this.selected,
    this.guide,
    this.tapCue = false,
    this.celebrateAt,
    this.pulses = true,
  });

  final double now;

  /// Remaining rotation (radians) and progress 0…1 of turning tiles.
  final Map<GridPosition, (double, double)> turns;

  /// Progress 0…1 of refusal shakes (locked tiles).
  final Map<GridPosition, double> shakes;

  /// Press depth 0…1 of tiles under a finger.
  final Map<GridPosition, double> pressed;
  final GridPosition? selected;
  final GridPosition? guide;
  final bool tapCue;

  /// When the victory surge started.
  final double? celebrateAt;

  /// Travelling pulses (off under reduced motion).
  final bool pulses;
}

/// Draws the Concept D board from cached rasters (see [SigTileArt]).
/// Owns the caches; [dispose] frees them.
final class SigBoardPainter {
  SigBoardPainter(this.p, {required double pixelRatio})
    : tiles = SigTileArt(p, pixelRatio: pixelRatio),
      devices = SigDeviceArt(p, pixelRatio: pixelRatio);

  final SignaturePalette p;
  final SigTileArt tiles;
  final SigDeviceArt devices;
  final SigPulses _pulses = SigPulses();

  Picture? _tray;
  Rect? _trayFrame;

  void paint(
    Canvas canvas,
    SigLayout l,
    LabScene scene,
    SigEnergy energy,
    SigFrame f,
  ) {
    if (l.tile <= 0) return;
    if (_trayFrame != l.frame) {
      _tray?.dispose();
      _tray = SigEffects.tray(p, l);
      _trayFrame = l.frame;
    }
    final tray = _tray;
    if (tray != null) canvas.drawPicture(tray);
    _links(canvas, l, scene, energy, f);
    for (final pos in scene.board.positions) {
      _tile(canvas, l, scene, energy, f, pos);
    }
    if (f.pulses) _travel(canvas, l, scene, energy, f);
    for (final pos in scene.board.positions) {
      final (lit, flow) = energy.tile(pos, f.now);
      if (flow == null || lit <= 0) continue;
      final r = l.tileRect(pos);
      if (flow.shorted) {
        SigEffects.short(canvas, r, p, f.now);
      } else if (scene.multiChannel) {
        SigEffects.chip(canvas, r, p, flow.channel, lit);
      }
    }
    _devices(canvas, l, scene, energy, f);
    _sparks(canvas, l, scene, energy, f);
    final guide = f.guide;
    if (guide != null) {
      final r = l.tileRect(guide);
      SigEffects.ring(
        canvas,
        r,
        l.radius,
        p.hint,
        0.5 + 0.5 * math.sin(f.now * 4.4),
      );
      if (f.tapCue) SigEffects.tapCue(canvas, r, p, f.now);
    }
    final sel = f.selected;
    if (sel != null) {
      SigEffects.ring(
        canvas,
        l.tileRect(sel),
        l.radius,
        p.core,
        0,
        width: 0.035,
      );
    }
  }

  void _tile(
    Canvas canvas,
    SigLayout l,
    LabScene scene,
    SigEnergy energy,
    SigFrame f,
    GridPosition pos,
  ) {
    final tile = scene.board.tileAt(pos);
    var r = l.tileRect(pos);
    if (tile.type == TileType.empty) {
      SigEffects.empty(canvas, p, r);
      return;
    }
    final shake = f.shakes[pos];
    if (shake != null) {
      final dx = math.sin(shake * math.pi * 5) * (1 - shake) * l.tile * 0.05;
      r = r.shift(Offset(dx, 0));
    }
    final turn = f.turns[pos];
    final remaining = turn?.$1 ?? 0;
    final k = turn?.$2 ?? 1;
    final down = f.pressed[pos] ?? 0;
    final scale =
        (turn == null ? 1.0 : 1 - 0.045 * math.sin(math.pi * k)) *
        (1 - 0.06 * down);
    final angle = tile.orientation * math.pi / 2 - remaining;
    final (lit, flow) = energy.tile(pos, f.now);
    final on = flow != null && lit > 0;
    final colour = on
        ? (flow.shorted ? p.danger : p.energyOf(flow.channel))
        : null;
    // Body: neutral (or steel) module, crossfading to the channel's face.
    // A short-circuited tile keeps its neutral face (the red X marks it).
    final tinted = on && !flow.shorted;
    if (!tinted || lit < 1) {
      SigTileArt.blit(
        canvas,
        tiles.body(l.tile, locked: tile.locked),
        r,
        scale: scale,
      );
    }
    if (tinted) {
      SigTileArt.blit(
        canvas,
        tiles.body(l.tile, locked: tile.locked, channel: flow.channel),
        r,
        scale: scale,
        opacity: lit,
      );
    }
    if (!on || lit < 1) {
      SigTileArt.blit(
        canvas,
        tiles.trackIdle(tile.type, l.tile, locked: tile.locked && !on),
        r,
        angle: angle,
        scale: scale,
      );
    }
    if (on && colour != null) {
      final flicker = flow.off != null
          ? 0.65 + 0.35 * math.sin(f.now * 60).abs()
          : 1.0;
      SigTileArt.blit(
        canvas,
        tiles.trackLit(tile.type, colour, l.tile),
        r,
        angle: angle,
        scale: scale,
        opacity: lit * flicker,
      );
      _surge(canvas, scene, f, pos, r, angle, tile.type, colour, flow);
    }
    if (shake != null) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(r, Radius.circular(l.radius)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = l.tile * 0.045
          ..color = p.danger.withValues(alpha: 1 - shake),
      );
    }
  }

  /// The victory surge: a bright wave that runs once along the circuit in
  /// flow order, then the circuit stays fully lit.
  void _surge(
    Canvas canvas,
    LabScene scene,
    SigFrame f,
    GridPosition pos,
    Rect r,
    double angle,
    TileType type,
    Color colour,
    SigFlow flow,
  ) {
    final at = f.celebrateAt;
    if (at == null || flow.off != null) return;
    final depth = scene.analysis.flowDepthAt(pos) ?? 0;
    final d = (f.now - at - depth * 0.05).abs();
    final flash = (1 - d / 0.2).clamp(0.0, 1.0);
    if (flash <= 0) return;
    SigTileArt.blit(
      canvas,
      tiles.trackLit(type, colour, r.width),
      r,
      angle: angle,
      opacity: flash * 0.75,
      paint: Paint()..blendMode = BlendMode.plus,
    );
  }

  void _travel(
    Canvas canvas,
    SigLayout l,
    LabScene scene,
    SigEnergy energy,
    SigFrame f,
  ) {
    _pulses.sync(scene, l);
    final fast = f.celebrateAt != null ? 1.6 : 1.0;
    for (final leg in _pulses.legs) {
      if (f.turns.containsKey(leg.cell)) continue;
      final (lit, flow) = energy.tile(leg.cell, f.now);
      if (flow == null || flow.off != null || lit < 1) continue;
      final k = SigPulses.progress(leg.depth, f.now - flow.on, speed: fast);
      if (k == null) continue;
      SigPulses.comet(
        canvas,
        leg,
        k,
        l.tile,
        p.energyOf(leg.channel),
        p.core,
        0.95,
      );
    }
  }

  void _links(
    Canvas canvas,
    SigLayout l,
    LabScene scene,
    SigEnergy energy,
    SigFrame f,
  ) {
    for (final s in scene.puzzle.sources) {
      SigEffects.link(
        canvas,
        p,
        l.tileEdge(s.anchor),
        l.deviceCenter(s.anchor),
        l.tile,
        p.energyOf(s.channel.value),
        1,
      );
    }
    for (final r in scene.puzzle.receivers) {
      SigEffects.link(
        canvas,
        p,
        l.tileEdge(r.anchor),
        l.deviceCenter(r.anchor),
        l.tile,
        p.energyOf(r.channel.value),
        energy.device(r.id, f.now),
      );
    }
  }

  void _devices(
    Canvas canvas,
    SigLayout l,
    LabScene scene,
    SigEnergy energy,
    SigFrame f,
  ) {
    final a = scene.analysis;
    final extent = l.device * SigGeometry.deviceHalf;
    for (final s in scene.puzzle.sources) {
      devices.paint(
        canvas,
        l.deviceCenter(s.anchor),
        extent,
        SigDeviceState(
          device: LabDevice.source,
          channel: s.channel.value,
          lit: 1,
          time: f.now,
          facing: s.anchor.side,
          badge: scene.multiChannel,
        ),
      );
    }
    for (final r in scene.puzzle.receivers) {
      final state = a.receiverState(r.id);
      final wrong =
          state == ReceiverState.wrongChannel ||
          state == ReceiverState.conflicted;
      final lit = energy.device(r.id, f.now);
      devices.paint(
        canvas,
        l.deviceCenter(r.anchor),
        extent,
        SigDeviceState(
          device: LabScene.deviceOf(r.kind),
          channel: r.channel.value,
          lit: lit,
          since: energy.deviceSince(r.id, f.now),
          time: f.now,
          wrong: wrong,
          celebrate: f.celebrateAt != null && lit > 0.99,
          facing: r.anchor.side,
          badge: scene.multiChannel,
        ),
      );
    }
  }

  void _sparks(
    Canvas canvas,
    SigLayout l,
    LabScene scene,
    SigEnergy energy,
    SigFrame f,
  ) {
    final life = energy.sparkLife();
    final anchors = {for (final r in scene.puzzle.receivers) r.id: r.anchor};
    var seed = 0;
    for (final s in energy.sparks) {
      final k = (f.now - s.at) / life;
      if (k < 0 || k > 1) continue;
      final cell = s.cell;
      final anchor = anchors[s.device];
      final at = cell != null
          ? l.tileRect(cell).center
          : anchor != null
          ? l.tileEdge(anchor)
          : null;
      if (at == null) continue;
      SigEffects.spark(
        canvas,
        at,
        l.tile * 0.62,
        p.energyOf(s.channel),
        p.core,
        k,
        seed++,
      );
    }
  }

  void dispose() {
    tiles.dispose();
    devices.dispose();
    _tray?.dispose();
    _tray = null;
  }

  /// The quarter-turn remaining at progress [k] for a turn that started
  /// [from] radians away: immediate start, magnetic overshoot, exact rest.
  static double remaining(double from, double k) =>
      from * (1 - SigMotion.turnCurve.transform(k.clamp(0.0, 1.0)));
}
