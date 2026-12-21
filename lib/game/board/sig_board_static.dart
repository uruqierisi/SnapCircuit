import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:snap_circuit/game/board/board_scene.dart';
import 'package:snap_circuit/game/board/sig_board_painter.dart';
import 'package:snap_circuit/game/board/sig_energy.dart';
import 'package:snap_circuit/game/board/sig_layout.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';

/// Which tiles of the board are static this frame, and what they look
/// like (Phase 18D Part 2): the painter draws the static ones from one
/// cached raster and only the changing ones (turning, pressed, shaking,
/// lighting up or fading out) tile by tile on top.
final class SigBoardStill {
  const SigBoardStill(this.key, this.changing);

  /// Equal for two frames whose static tiles draw the same.
  final Object key;

  /// Tiles drawn directly this frame.
  final Set<GridPosition> changing;
}

abstract final class SigBoardStatic {
  /// Seconds the victory surge flash lasts on one tile, either side of its
  /// moment (see `SigBoardPainter._surge`).
  static const double surgeHalf = 0.12;

  /// Most seconds between the surge reaching two successive flow depths.
  static const double surgeStep = 0.05;

  /// Most seconds the wave takes from the source to the deepest tile, so
  /// the whole surge stays within 250–450 ms on any board (Phase 18E).
  static const double surgeSpread = 0.2;

  /// Seconds the whole surge lasts on [scene].
  static double surgeLength(BoardScene scene) =>
      deepestOf(scene) * surgeStepOf(scene) + 2 * surgeHalf;

  /// The surge's step on [scene]: deep circuits run faster.
  static double surgeStepOf(BoardScene scene) {
    final deepest = deepestOf(scene);
    if (deepest == 0) return surgeStep;
    return math.min(surgeStep, surgeSpread / deepest);
  }

  static BoardScene? _deepScene;
  static int _deepest = 0;

  /// The deepest flow depth on [scene] (memoised for the last scene).
  static int deepestOf(BoardScene scene) {
    if (identical(scene, _deepScene)) return _deepest;
    var deepest = 0;
    for (final pos in scene.board.positions) {
      final d = scene.analysis.flowDepthAt(pos) ?? 0;
      if (d > deepest) deepest = d;
    }
    _deepScene = scene;
    return _deepest = deepest;
  }

  /// The static part of the tiles, or null while the victory surge runs
  /// over all of them.
  static SigBoardStill? of(
    BoardScene scene,
    SigLayout l,
    SigEnergy energy,
    SigFrame f,
  ) {
    if (_surging(scene, f)) return null;
    final waving = <GridPosition>{};
    for (final w in energy.waves) {
      if (f.now - w.at > SigEnergy.waveLife) continue;
      if (w.complete) {
        for (final pos in scene.board.positions) {
          if (energy.tile(pos, f.now).$2?.off == null &&
              energy.tile(pos, f.now).$2 != null) {
            waving.add(pos);
          }
        }
      } else {
        waving.addAll(w.cells);
      }
    }
    final changing = <GridPosition>{};
    final states = <int>[];
    for (final pos in scene.board.positions) {
      final state = waving.contains(pos)
          ? null
          : _state(scene.board.tileAt(pos), energy, f, pos);
      if (state == null) {
        changing.add(pos);
        states.add(_changing);
      } else {
        states.add(state);
      }
    }
    return SigBoardStill(_TilesKey(l.frame, states), changing);
  }

  static const int _changing = -1;

  /// How a static tile looks, packed in an int; null while it changes.
  static int? _state(Tile tile, SigEnergy energy, SigFrame f, GridPosition p) {
    if (f.turns.containsKey(p) || f.shakes.containsKey(p)) return null;
    if ((f.pressed[p] ?? 0) > 0 || f.landings.containsKey(p)) return null;
    final (_, flow) = energy.tile(p, f.now);
    var light = 0; // dark
    if (flow != null) {
      final off = flow.off;
      if (off == null) {
        if (f.now < flow.on + SigEnergy.rise) return null;
        light = flow.shorted ? 1 : 2 + flow.channel;
      } else if (f.now < off + SigEnergy.fall) {
        return null;
      }
    }
    return ((light * 8 + tile.type.index) * 4 + tile.orientation) * 2 +
        (tile.locked ? 1 : 0);
  }

  static bool _surging(BoardScene scene, SigFrame f) {
    final at = f.celebrateAt;
    if (at == null || f.now < at - surgeHalf) return false;
    return f.now <= at - surgeHalf + surgeLength(scene);
  }
}

final class _TilesKey {
  _TilesKey(this.frame, this.states);

  final Object frame;
  final List<int> states;

  @override
  bool operator ==(Object other) =>
      other is _TilesKey &&
      other.frame == frame &&
      listEquals(other.states, states);

  @override
  int get hashCode => Object.hash(frame, Object.hashAll(states));
}
