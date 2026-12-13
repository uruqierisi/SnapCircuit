import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/game.dart';
import 'package:snap_circuit/app/theme/tokens/dimensions.dart';
import 'package:snap_circuit/app/theme/tokens/palette.dart';
import 'package:snap_circuit/design_lab/board/lab_board_painter.dart';
import 'package:snap_circuit/design_lab/board/lab_scene.dart';
import 'package:snap_circuit/design_lab/concept.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';

/// Flame host of a design-lab board: renders the concept art every frame
/// (energy waves, sparks, spinning fans) and animates rotations with the
/// production magnetic-snap curve.
class LabBoardGame extends FlameGame {
  LabBoardGame({
    required this.scene,
    required this.look,
    this.celebrate = false,
    this.guide,
  });

  LabScene scene;
  LabLook look;
  bool celebrate;
  GridPosition? guide;

  double _time = 0;
  final Map<GridPosition, ({double from, double elapsed})> _turns = {};

  double get time => _time;

  @override
  Color backgroundColor() => Palette.transparent;

  /// Shows [next]; when [turned] is given the tile animates a quarter turn.
  void show(LabScene next, {GridPosition? turned}) {
    if (turned != null && !identical(next, scene)) {
      final now = _remaining(turned);
      _turns[turned] = (from: now + math.pi / 2, elapsed: 0);
      guide = null;
    }
    scene = next;
  }

  double _remaining(GridPosition p) {
    final t = _turns[p];
    if (t == null) return 0;
    final seconds = Motion.tileRotate.inMicroseconds / 1e6;
    final k = (t.elapsed / seconds).clamp(0.0, 1.0);
    return t.from * (1 - Motion.rotateCurve.transform(k));
  }

  /// The tile under [point] (game coordinates), if any.
  GridPosition? tileAt(Offset point) =>
      LabBoardPainter(scene, look).hitTest(size.toSize(), point);

  @override
  void update(double dt) {
    super.update(dt);
    _time += dt;
    final seconds = Motion.tileRotate.inMicroseconds / 1e6;
    for (final p in _turns.keys.toList()) {
      final t = _turns[p]!;
      final elapsed = t.elapsed + dt;
      if (elapsed >= seconds) {
        _turns.remove(p);
      } else {
        _turns[p] = (from: t.from, elapsed: elapsed);
      }
    }
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    LabBoardPainter(scene, look).paint(
      canvas,
      size.toSize(),
      time: _time,
      turn: {for (final p in _turns.keys) p: _remaining(p)},
      celebrate: celebrate,
      guide: guide,
    );
  }
}
