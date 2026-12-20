import 'dart:math' as math;
import 'dart:ui';

import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/game/board/board_scene.dart';
import 'package:snap_circuit/game/board/sig_board_layers.dart';
import 'package:snap_circuit/game/board/sig_board_static.dart';
import 'package:snap_circuit/game/board/sig_device_art.dart';
import 'package:snap_circuit/game/board/sig_effects.dart';
import 'package:snap_circuit/game/board/sig_energy.dart';
import 'package:snap_circuit/game/board/sig_energy_motion.dart';
import 'package:snap_circuit/game/board/sig_feel.dart';
import 'package:snap_circuit/game/board/sig_layout.dart';
import 'package:snap_circuit/game/board/sig_pulses.dart';
import 'package:snap_circuit/game/board/sig_raster_cache.dart';
import 'package:snap_circuit/game/board/sig_tile_art.dart';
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
    this.landings = const {},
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

  /// Travelling pulses, crackles and breathing (off under reduced
  /// motion).
  final bool pulses;

  /// Progress 0…1 of the snap flash of tiles that just landed a turn.
  final Map<GridPosition, double> landings;
}

/// Draws the Concept D board from cached rasters (see [SigTileArt]).
/// Owns the caches; [dispose] frees them.
final class SigBoardPainter {
  SigBoardPainter(this.p, {required double pixelRatio})
    : tiles = SigTileArt(p, pixelRatio: pixelRatio),
      devices = SigDeviceArt(p, pixelRatio: pixelRatio),
      _trayRaster = SigRasterCache(pixelRatio: pixelRatio),
      _tileRaster = SigRasterCache(pixelRatio: pixelRatio);

  final SignaturePalette p;
  final SigTileArt tiles;
  final SigDeviceArt devices;
  final SigPulses _pulses = SigPulses();

  Picture? _tray;
  Rect? _trayFrame;

  /// Static parts drawn from one raster each (Phase 18D Part 2): the tray
  /// always, the tiles while none moves (see [SigBoardStatic]).
  final SigRasterCache _trayRaster;
  final SigRasterCache _tileRaster;

  /// Off in tests that compare against direct drawing.
  bool rasterCache = true;

  /// Whether the static tiles are held as one raster.
  bool get tilesFromRaster => _tileRaster.holdsImage;

  void paint(
    Canvas canvas,
    SigLayout l,
    BoardScene scene,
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
    if (tray != null) {
      if (rasterCache) {
        _trayRaster.draw(
          canvas,
          l.frame.inflate(l.tile * 0.6),
          l.frame,
          (c) => c.drawPicture(tray),
        );
      } else {
        canvas.drawPicture(tray);
      }
    }
    SigBoardLayers.charge(canvas, p, l, scene, energy, f);
    SigBoardLayers.links(canvas, p, l, scene, energy, f);
    final still = rasterCache ? SigBoardStatic.of(scene, l, energy, f) : null;
    if (still == null) {
      for (final pos in scene.board.positions) {
        _tile(canvas, l, scene, energy, f, pos);
      }
    } else {
      // The static tiles from one raster, then the changing ones on top.
      _tileRaster.draw(
        canvas,
        l.frame.inflate(l.tile * (SigTileArt.margin + 0.1)),
        still.key,
        (c) {
          for (final pos in scene.board.positions) {
            if (!still.changing.contains(pos)) {
              _tile(c, l, scene, energy, f, pos);
            }
          }
        },
      );
      for (final pos in still.changing) {
        _tile(canvas, l, scene, energy, f, pos);
      }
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
      if (f.pulses && !flow.shorted && lit >= 1 && !f.turns.containsKey(pos)) {
        SigFeel.crackle(
          canvas,
          r,
          pos,
          f.now,
          p.energyOf(flow.channel),
          p.coreOf(flow.channel),
        );
      }
    }
    for (final MapEntry(key: pos, value: k) in f.landings.entries) {
      SigFeel.snap(canvas, l.tileRect(pos), l.radius, k, p.core);
    }
    _devices(canvas, l, scene, energy, f);
    SigBoardLayers.sparks(canvas, p, l, scene, energy, f);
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
    BoardScene scene,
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
    if (turn != null) {
      // The tile lifts off its socket while it turns, then settles.
      SigFeel.shadow(canvas, r, l.radius, k, p.shadow);
      r = r.shift(Offset(0, SigFeel.liftAt(r, k)));
    }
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
    BoardScene scene,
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
    final d = (f.now - at - depth * SigBoardStatic.surgeStepOf(scene)).abs();
    final flash = (1 - d / SigBoardStatic.surgeHalf).clamp(0.0, 1.0);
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
    BoardScene scene,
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
      SigEnergyMotion.pulse(canvas, p, leg, k, l.tile, f.now);
    }
  }

  void _devices(
    Canvas canvas,
    SigLayout l,
    BoardScene scene,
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
          device: DeviceModel.source,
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
          device: scene.modelOf(r),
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

  void dispose() {
    tiles.dispose();
    devices.dispose();
    _tray?.dispose();
    _tray = null;
    _trayRaster.dispose();
    _tileRaster.dispose();
  }

  /// The quarter-turn remaining at progress [k] for a turn that started
  /// [from] radians away: immediate start, magnetic overshoot, exact rest.
  static double remaining(double from, double k) =>
      from * (1 - SigMotion.turnCurve.transform(k.clamp(0.0, 1.0)));
}
