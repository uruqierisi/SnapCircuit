import 'dart:math' as math;
import 'dart:ui';

import 'package:snap_circuit/design_lab/art/art_for.dart';
import 'package:snap_circuit/design_lab/art/concept_art.dart';
import 'package:snap_circuit/design_lab/art/glyphs.dart';
import 'package:snap_circuit/design_lab/board/lab_scene.dart';
import 'package:snap_circuit/design_lab/concept.dart';
import 'package:snap_circuit/game/board/board_layout.dart';
import 'package:snap_circuit/game/board/channel_symbol.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';

/// Paints a [LabScene] in a concept, with the production [BoardLayout]
/// geometry so every concept is judged on the real board sizes.
final class LabBoardPainter {
  const LabBoardPainter(this.scene, this.look);

  final LabScene scene;
  final LabLook look;

  BoardLayout layoutFor(Size size) => BoardLayout.fit(
    width: size.width,
    height: size.height,
    rows: scene.board.rows,
    cols: scene.board.cols,
    terminalSides: scene.terminalSides,
  );

  /// Vertical offset that centres the whole assembly (board plus devices)
  /// in [size]; the production layout anchors it to the top instead.
  double centreOffset(Size size, BoardLayout layout) {
    final bounds = layout.assemblyBounds([
      for (final s in scene.puzzle.sources) s.anchor,
      for (final r in scene.puzzle.receivers) r.anchor,
    ]);
    return math.max(0, (size.height - bounds.height) / 2 - bounds.top);
  }

  /// The tile under [point] in a board painted into [size].
  GridPosition? hitTest(Size size, Offset point) {
    final layout = layoutFor(size);
    return layout.hitTest(point.translate(0, -centreOffset(size, layout)));
  }

  /// [turn] holds the remaining rotation (radians) of animating tiles.
  void paint(
    Canvas canvas,
    Size size, {
    double time = 0,
    Map<GridPosition, double> turn = const {},
    bool celebrate = false,
    GridPosition? guide,
  }) {
    final layout = layoutFor(size);
    if (layout.tileSize <= 0) return;
    canvas
      ..save()
      ..translate(0, centreOffset(size, layout));
    _paint(canvas, layout, time, turn, celebrate, guide);
    canvas.restore();
  }

  void _paint(
    Canvas canvas,
    BoardLayout layout,
    double time,
    Map<GridPosition, double> turn,
    bool celebrate,
    GridPosition? guide,
  ) {
    final art = artFor(look);
    final p = look.palette;
    final radius = tileRadiusFor(look.concept, layout.tileSize);
    art.paintTray(
      canvas,
      RRect.fromRectAndRadius(
        layout.frame,
        Radius.circular(layout.frameRadius),
      ),
    );
    final a = scene.analysis;
    for (final pos in scene.board.positions) {
      final tile = scene.board.tileAt(pos);
      final rect = layout.tileRect(pos);
      if (tile.type == TileType.empty) {
        art.paintEmpty(canvas, rect, radius);
        continue;
      }
      final channels = a.channelsAt(pos);
      final channel = channels.isEmpty ? null : channels.first.value;
      art.paintTile(
        canvas,
        rect,
        radius,
        TileLook(
          type: tile.type,
          locked: tile.locked,
          body: p.bodyAt(pos.row, pos.col),
          angle: tile.orientation * math.pi / 2 - (turn[pos] ?? 0),
          power: channel == null ? null : p.channel(channel),
          shorted: a.isShorted(pos),
          symbol: scene.multiChannel && channel != null
              ? ChannelSymbol.forChannel(channel)
              : null,
          pulse: time * 0.8 - (a.flowDepthAt(pos) ?? 0) * 0.11,
        ),
      );
    }
    final link = layout.tileSize * art.conductorFraction;
    for (final s in scene.puzzle.sources) {
      final colour = p.channel(s.channel.value);
      art
        ..paintLink(
          canvas,
          layout.tileEdgePoint(s.anchor),
          layout.terminalCenter(s.anchor),
          link,
          colour,
        )
        ..paintDevice(
          canvas,
          layout.terminalCenter(s.anchor),
          layout.terminalSize,
          DeviceLook(
            device: LabDevice.source,
            channel: colour,
            symbol: ChannelSymbol.forChannel(s.channel.value),
            mood: DeviceMood.on,
            time: time,
          ),
        );
    }
    for (final r in scene.puzzle.receivers) {
      final colour = p.channel(r.channel.value);
      final mood = switch (a.receiverState(r.id)) {
        ReceiverState.powered =>
          celebrate ? DeviceMood.celebrate : DeviceMood.on,
        ReceiverState.unpowered => DeviceMood.off,
        ReceiverState.wrongChannel ||
        ReceiverState.conflicted => DeviceMood.wrong,
      };
      art
        ..paintLink(
          canvas,
          layout.tileEdgePoint(r.anchor),
          layout.terminalCenter(r.anchor),
          link,
          mood == DeviceMood.off || mood == DeviceMood.wrong ? null : colour,
        )
        ..paintDevice(
          canvas,
          layout.terminalCenter(r.anchor),
          layout.terminalSize,
          DeviceLook(
            device: LabScene.deviceOf(r.kind),
            channel: colour,
            symbol: ChannelSymbol.forChannel(r.channel.value),
            mood: mood,
            time: time,
          ),
        );
    }
    if (guide != null) _guide(canvas, layout.tileRect(guide), radius, time);
  }

  /// Tutorial focus: a breathing ring and a tap ripple on the target tile.
  void _guide(Canvas canvas, Rect r, double radius, double time) {
    final p = look.palette;
    final breathe = ConceptArt.wave(time * 0.7);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        r.inflate(r.width * (0.05 + 0.03 * breathe)),
        Radius.circular(radius * 1.3),
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(2.5, r.width * 0.035)
        ..color = p.accent,
    );
    final ripple = (time * 0.8) % 1;
    final c = r.center + Offset(r.width * 0.24, r.width * 0.24);
    canvas
      ..drawCircle(
        c,
        r.width * (0.08 + 0.16 * ripple),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.5, r.width * 0.02)
          ..color = p.accent.withValues(alpha: 1 - ripple),
      )
      ..drawCircle(c, r.width * 0.075, Paint()..color = p.accent)
      ..drawCircle(c, r.width * 0.035, Paint()..color = p.onAccent);
  }
}
