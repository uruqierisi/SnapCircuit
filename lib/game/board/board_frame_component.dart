import 'dart:ui';

import 'package:flame/components.dart';

import 'package:snap_circuit/app/theme/board_style.dart';
import 'package:snap_circuit/game/board/board_layout.dart';
import 'package:snap_circuit/game/board/tile_painter.dart';

/// The raised board frame and the recessed well the tiles sit in.
class BoardFrameComponent extends PositionComponent {
  BoardFrameComponent({required this._style});

  BoardStyle _style;
  BoardLayout? _layout;

  set style(BoardStyle value) => _style = value;

  void place(BoardLayout layout) {
    _layout = layout;
    position = Vector2(layout.frame.left, layout.frame.top);
    size = Vector2(layout.frame.width, layout.frame.height);
  }

  @override
  void render(Canvas canvas) {
    final layout = _layout;
    if (layout == null || size.x <= 0) return;
    final outer = Rect.fromLTWH(0, 0, size.x, size.y);
    final radius = Radius.circular(layout.frameRadius);
    final lip = layout.padding * 0.5;
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(outer.shift(Offset(0, lip)), radius),
        Paint()..color = TilePainter.shade(_style.frame, -0.1),
      )
      ..drawRRect(
        RRect.fromRectAndRadius(outer, radius),
        Paint()..color = _style.frame,
      )
      ..drawRRect(
        RRect.fromRectAndRadius(
          outer.deflate(layout.padding * 0.5),
          Radius.circular(layout.frameRadius * 0.7),
        ),
        Paint()..color = _style.well,
      );
  }
}
