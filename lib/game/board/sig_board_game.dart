import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/game.dart';
import 'package:flutter/animation.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/app/theme/tokens/palette.dart';
import 'package:snap_circuit/game/board/board_scene.dart';
import 'package:snap_circuit/game/board/sig_board_painter.dart';
import 'package:snap_circuit/game/board/sig_energy.dart';
import 'package:snap_circuit/game/board/sig_feel.dart';
import 'package:snap_circuit/game/board/sig_layout.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';

/// Flame host of the Concept D board. The board is laid out once per size
/// (bottom-anchored), so overlays never move it. Rotations, refusals,
/// energy propagation and the victory sweep animate here; [onCue] reports
/// the moments that sound and haptics follow.
class SigBoardGame extends FlameGame {
  SigBoardGame({
    required BoardScene scene,
    required SignaturePalette palette,
    required this.pixelRatio,
    this.reducedMotion = false,
    this.guide,
    this.tapCue = false,
    this.onCue,
  }) : _scene = scene,
       _palette = palette,
       _painter = SigBoardPainter(palette, pixelRatio: pixelRatio) {
    _energy.update(scene, 0, instant: true);
  }

  final double pixelRatio;
  bool reducedMotion;

  /// Steady decoration (PERF-004): false while frames run long.
  bool decor = true;
  GridPosition? guide;
  GridPosition? selected;
  bool tapCue;
  void Function(SigCue cue)? onCue;

  BoardScene _scene;
  SignaturePalette _palette;
  SigBoardPainter _painter;
  final SigEnergy _energy = SigEnergy();
  double _time = 0;
  double? _celebrateAt;
  final Map<GridPosition, ({double from, double elapsed, double length})>
  _turns = {};
  final Map<GridPosition, double> _shakes = {};

  /// Tiles whose turn just landed: snap flash progress 0…1.
  final Map<GridPosition, double> _landed = {};

  /// Tiles under a finger: press depth 0…1 and whether still held.
  final Map<GridPosition, ({double depth, bool held})> _pressed = {};

  BoardScene get scene => _scene;
  double get time => _time;

  static double _seconds(Duration d) => d.inMicroseconds / 1e6;

  SigLayout get layout => layoutFor(_scene, size.x, size.y);

  /// The board layout for [scene] in a [width] × [height] area: the single
  /// source for drawing, hit-testing, tests and evidence drivers.
  static SigLayout layoutFor(BoardScene scene, double width, double height) =>
      SigLayout.fit(
        width: width,
        height: height,
        rows: scene.board.rows,
        cols: scene.board.cols,
        sides: scene.terminalSides,
        align: SigGeometry.boardAlign,
      );

  /// Channel of the most recent connection (Phase 18E sound identity).
  int get connectChannel => _energy.connectChannel;

  /// Seconds until the energy currently travelling has fully arrived.
  double get settleIn => _energy.settleIn(_time);

  set palette(SignaturePalette value) {
    if (identical(value, _palette)) return;
    _painter.dispose();
    _palette = value;
    _painter = SigBoardPainter(value, pixelRatio: pixelRatio);
  }

  /// Shows [next]; [turned] animates a quarter turn on that tile. Rapid
  /// taps add up: the remaining angle carries into the next turn, so the
  /// drawing always lands on the engine's orientation.
  void show(BoardScene next, {GridPosition? turned}) {
    if (turned != null && !identical(next, _scene) && !reducedMotion) {
      final t = _turns[turned];
      final left = t == null
          ? 0.0
          : SigBoardPainter.remaining(
              t.from,
              (t.elapsed / t.length).clamp(0, 1),
            );
      _turns[turned] = (
        from: left + math.pi / 2,
        elapsed: 0,
        length: _seconds(SigMotion.rotate),
      );
    }
    if (turned != null) {
      guide = null;
      _pressed.remove(turned);
    }
    _scene = next;
    _energy.update(next, _time, instant: reducedMotion);
  }

  /// Back to [start] (retry or replay): every tile that differs turns
  /// forward to its start orientation, staggered from the source outward.
  void resetTo(BoardScene start) {
    if (!reducedMotion) {
      var i = 0;
      for (final pos in start.board.positions) {
        final from = _scene.board.tileAt(pos).orientation;
        final to = start.board.tileAt(pos).orientation;
        final quarters = (to - from) % 4;
        if (quarters == 0) continue;
        _turns[pos] = (
          from: quarters * math.pi / 2,
          elapsed: -i * _seconds(SigMotion.resetStagger),
          length: _seconds(SigMotion.reset),
        );
        i++;
      }
    }
    _pressed.clear();
    _scene = start;
    _energy.update(start, _time, instant: reducedMotion);
  }

  /// Touch-down on [p]: the tile sinks immediately (before the turn).
  void press(GridPosition? p) {
    if (p == null || reducedMotion) return;
    _pressed[p] = (depth: _pressed[p]?.depth ?? 0, held: true);
  }

  /// The finger left without a turn (cancel or refused tap).
  void release() {
    for (final p in _pressed.keys.toList()) {
      final v = _pressed[p];
      if (v != null) _pressed[p] = (depth: v.depth, held: false);
    }
  }

  /// Whether every turn has landed (no tile mid-rotation).
  bool get still => _turns.isEmpty;

  /// The angle (radians) tile [p] still has to turn before it shows the
  /// engine's orientation; 0 when it is at rest.
  /// Draws without the static-board rasters (to compare against them).
  @visibleForTesting
  set rasterCache(bool on) => _painter.rasterCache = on;

  @visibleForTesting
  bool get tilesFromRaster => _painter.tilesFromRaster;

  @visibleForTesting
  double remainingAt(GridPosition p) {
    final t = _turns[p];
    if (t == null) return 0;
    return SigBoardPainter.remaining(
      t.from,
      (t.elapsed / t.length).clamp(0, 1),
    );
  }

  /// A refused tap (locked tile, or no moves): shake and red flash.
  void refuse(GridPosition p) {
    _shakes[p] = 0;
    onCue?.call(SigCue.wrong);
  }

  /// Starts the victory sweep along the powered circuit.
  void celebrate() => _celebrateAt = reducedMotion ? null : _time;

  GridPosition? tileAt(Offset point) => layout.hitTest(point);

  @override
  Color backgroundColor() => Palette.transparent;

  @override
  void update(double dt) {
    super.update(dt);
    _time += dt;
    for (final p in _turns.keys.toList()) {
      final t = _turns[p];
      if (t == null) continue;
      final elapsed = t.elapsed + dt;
      if (elapsed >= t.length) {
        _turns.remove(p);
        if (!reducedMotion) _landed[p] = 0;
      } else {
        _turns[p] = (from: t.from, elapsed: elapsed, length: t.length);
      }
    }
    final step = dt / _seconds(SigMotion.press);
    for (final p in _pressed.keys.toList()) {
      final v = _pressed[p];
      if (v == null) continue;
      final depth = (v.depth + (v.held ? step : -step)).clamp(0.0, 1.0);
      if (!v.held && depth <= 0) {
        _pressed.remove(p);
      } else {
        _pressed[p] = (depth: depth, held: v.held);
      }
    }
    for (final p in _landed.keys.toList()) {
      final k = (_landed[p] ?? 1) + dt / SigFeel.landing;
      if (k >= 1) {
        _landed.remove(p);
      } else {
        _landed[p] = k;
      }
    }
    final shake = _seconds(SigMotion.shake);
    for (final p in _shakes.keys.toList()) {
      final k = (_shakes[p] ?? 1) + dt / shake;
      if (k >= 1) {
        _shakes.remove(p);
      } else {
        _shakes[p] = k;
      }
    }
    final cues = _energy.due(_time);
    final sink = onCue;
    if (sink != null) cues.forEach(sink);
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    _painter.paint(
      canvas,
      layout,
      _scene,
      _energy,
      SigFrame(
        now: _time,
        turns: {
          for (final MapEntry(key: p, value: t) in _turns.entries)
            p: (
              SigBoardPainter.remaining(
                t.from,
                (t.elapsed / t.length).clamp(0, 1),
              ),
              (t.elapsed / t.length).clamp(0, 1),
            ),
        },
        shakes: reducedMotion ? const {} : Map.of(_shakes),
        pressed: {
          for (final MapEntry(key: p, value: v) in _pressed.entries)
            p: Curves.easeOut.transform(v.depth),
        },
        pulses: !reducedMotion,
        decor: decor,
        landings: Map.of(_landed),
        selected: selected,
        guide: guide,
        tapCue: tapCue,
        celebrateAt: _celebrateAt,
      ),
    );
  }

  @override
  void onRemove() {
    _painter.dispose();
    super.onRemove();
  }
}
