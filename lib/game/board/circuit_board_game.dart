import 'dart:ui';

import 'package:flame/game.dart';

import 'package:snap_circuit/app/theme/board_style.dart';
import 'package:snap_circuit/app/theme/tokens/dimensions.dart';
import 'package:snap_circuit/app/theme/tokens/palette.dart';
import 'package:snap_circuit/game/board/board_frame_component.dart';
import 'package:snap_circuit/game/board/board_layout.dart';
import 'package:snap_circuit/game/board/device_painter.dart';
import 'package:snap_circuit/game/board/power_view.dart';
import 'package:snap_circuit/game/board/terminal_component.dart';
import 'package:snap_circuit/game/board/tile_component.dart';
import 'package:snap_circuit/game/board/tutorial_guide_component.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';
import 'package:snap_circuit/game/state/game_session.dart';
import 'package:snap_circuit/game/state/session_rejection.dart';

/// Renders one [GameSession] and forwards taps (TDD §5). It owns no rules:
/// every tap goes to [onTileTap], which applies it to the authoritative
/// session; the new session comes back through [present].
class CircuitBoardGame extends FlameGame {
  CircuitBoardGame({
    required this._style,
    required this.onTileTap,
    bool reduceMotion = false,
  }) : _reduceMotion = reduceMotion,
       _motion = TileMotion.resolve(reduceMotion: reduceMotion);

  /// Applies a tap. Returns the rejection, or null when it was accepted
  /// (or ignored while the app is busy).
  final SessionRejection? Function(GridPosition cell) onTileTap;

  BoardStyle _style;
  bool _reduceMotion;
  TileMotion _motion;

  final Map<GridPosition, TileComponent> _tiles = {};
  final List<TerminalComponent> _terminals = [];
  BoardFrameComponent? _frame;
  BoardLayout? _layout;
  GameSession? _session;
  PowerView? _power;
  TutorialGuideComponent? _guide;
  GridPosition? _guideCell;

  /// Called once when the player taps the guided tile.
  void Function()? onGuideTapped;

  /// The tile the tutorial points at, if any.
  GridPosition? get guideCell => _guideCell;

  GameSession? get session => _session;
  BoardLayout? get layout => _layout;
  PowerView? get power => _power;
  Map<GridPosition, TileComponent> get tiles => Map.unmodifiable(_tiles);
  List<TerminalComponent> get terminals => List.unmodifiable(_terminals);

  @override
  Color backgroundColor() => Palette.transparent;

  set style(BoardStyle value) {
    if (value == _style) return;
    _style = value;
    _frame?.style = value;
    _guide?.style = value;
    for (final t in _tiles.values) {
      t.style = value;
    }
    for (final t in _terminals) {
      t.style = value;
    }
  }

  set reduceMotion(bool value) {
    if (value == _reduceMotion) return;
    _reduceMotion = value;
    _motion = TileMotion.resolve(reduceMotion: value);
    for (final t in _tiles.values) {
      t.motion = _motion;
    }
    for (final t in _terminals) {
      t.fade = _motion.powerFade;
    }
    _guide?.animate = !value;
  }

  /// Points the tutorial guide at [cell], or removes it (null).
  void guide(GridPosition? cell) {
    if (cell == _guideCell) return;
    _guideCell = cell;
    _guide?.removeFromParent();
    _guide = null;
    if (cell == null) return;
    final g = TutorialGuideComponent(style: _style, animate: !_reduceMotion);
    _guide = g;
    add(g);
    _placeGuide();
  }

  void _placeGuide() {
    final cell = _guideCell;
    final layout = _layout;
    final g = _guide;
    if (cell == null || layout == null || g == null) return;
    final r = layout.tileRect(cell);
    g
      ..position = Vector2(r.center.dx, r.center.dy)
      ..size = Vector2.all(r.width);
  }

  /// Shows [next]. A new attempt rebuilds the board with an opening power
  /// sweep; a later state of the same attempt animates only what changed.
  void present(GameSession next) {
    final previous = _session;
    _session = next;
    final power = PowerView.of(next.puzzle, next.analysis);
    _power = power;
    // Before onLoad finishes, the session is kept and shown by onLoad.
    if (!_ready) return;
    final sameAttempt =
        previous != null &&
        previous.attemptId == next.attemptId &&
        _tiles.isNotEmpty;
    if (!sameAttempt) {
      _build(next);
    } else {
      for (final entry in _tiles.entries) {
        entry.value.showTile(
          next.puzzle.board.tileAt(entry.key),
          animate: true,
        );
      }
    }
    _showPower(power, opening: !sameAttempt);
  }

  /// Plays the win flourish on powered tiles and devices.
  void celebrate() {
    for (final t in _tiles.values) {
      if (t.power.isPowered) t.celebrate();
    }
    for (final t in _terminals) {
      t.celebrate();
    }
  }

  /// Applies a tap on [cell] (from a tile, or a screen-reader action) and
  /// plays refusal feedback when the session rejects it.
  void tapCell(GridPosition cell) {
    if (cell == _guideCell) {
      guide(null);
      onGuideTapped?.call();
    }
    final rejection = onTileTap(cell);
    final tile = _tiles[cell];
    if (tile == null) return;
    switch (rejection) {
      case SessionRejection.tileLocked:
        tile.refuse(locked: true);
      case SessionRejection.tileFixed:
        tile.refuse(locked: false);
      case _:
        break;
    }
  }

  bool _ready = false;

  @override
  Future<void> onLoad() async {
    _ready = true;
    final s = _session;
    if (s != null) present(s);
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    _relayout();
  }

  void _build(GameSession session) {
    for (final c in [..._tiles.values, ..._terminals, ?_frame]) {
      c.removeFromParent();
    }
    _tiles.clear();
    _terminals.clear();
    final frame = BoardFrameComponent(style: _style);
    _frame = frame;
    add(frame);
    final puzzle = session.puzzle;
    final decor = _decor(session.levelId, puzzle.board);
    for (final p in puzzle.board.positions) {
      final tile = TileComponent(
        cell: p,
        tile: puzzle.board.tileAt(p),
        decorIndex: decor[p] ?? 0,
        style: _style,
        motion: _motion,
        onTap: tapCell,
      );
      _tiles[p] = tile;
      add(tile);
    }
    for (final s in puzzle.sources) {
      _terminals.add(
        TerminalComponent(
          id: s.id,
          art: const SourceArt(),
          anchorPoint: s.anchor,
          channel: s.channel.value,
          style: _style,
          fade: _motion.powerFade,
        ),
      );
    }
    for (final r in puzzle.receivers) {
      _terminals.add(
        TerminalComponent(
          id: r.id,
          art: DeviceArt(r.kind),
          anchorPoint: r.anchor,
          channel: r.channel.value,
          style: _style,
          fade: _motion.powerFade,
        ),
      );
    }
    _terminals.forEach(add);
    _relayout();
  }

  void _relayout() {
    final session = _session;
    if (session == null || _tiles.isEmpty) return;
    final puzzle = session.puzzle;
    final layout = BoardLayout.fit(
      width: size.x,
      height: size.y,
      rows: puzzle.board.rows,
      cols: puzzle.board.cols,
      terminalSides: {
        for (final s in puzzle.sources) s.anchor.side,
        for (final r in puzzle.receivers) r.anchor.side,
      },
    );
    _layout = layout;
    _frame?.place(layout);
    for (final entry in _tiles.entries) {
      final rect = layout.tileRect(entry.key);
      entry.value
        ..position = Vector2(rect.center.dx, rect.center.dy)
        ..size = Vector2.all(rect.width);
    }
    for (final t in _terminals) {
      t.place(layout);
    }
    _placeGuide();
  }

  void _showPower(PowerView power, {required bool opening}) {
    final perTile = Motion.resolve(
      Motion.powerFlowPerTile,
      reduceMotion: _reduceMotion,
    );
    var settle = 0.0;
    for (final t in _tiles.values) {
      if (t.rotationRemaining > settle) settle = t.rotationRemaining;
    }
    final base = opening
        ? Motion.resolve(Motion.standard, reduceMotion: _reduceMotion)
        : Duration(microseconds: (settle * 1e6).round());
    // Stagger newly powered tiles outward from the shallowest one.
    var minDepth = 1 << 30;
    for (final entry in _tiles.entries) {
      final next = power.at(entry.key);
      if (next.isPowered && !entry.value.power.isPowered) {
        final d = next.depth ?? 0;
        if (d < minDepth) minDepth = d;
      }
    }
    Duration delayFor(int? depth) =>
        base + perTile * ((depth ?? minDepth) - minDepth).clamp(0, 64);
    for (final entry in _tiles.entries) {
      final next = power.at(entry.key);
      entry.value
        ..showLinks(power.links[entry.key] ?? const {})
        ..showPower(next, delay: delayFor(next.depth));
    }
    final session = _session;
    if (session == null) return;
    for (final t in _terminals) {
      final depth = power.at(t.anchorPoint.cell).depth;
      final on = switch (t.art) {
        SourceArt() => power.sources.contains(t.id),
        DeviceArt() => power.receivers[t.id] == ReceiverState.powered,
      };
      final state = power.receivers[t.id];
      t.showPowered(
        on,
        wrong:
            state == ReceiverState.wrongChannel ||
            state == ReceiverState.conflicted,
        delay: t.art is SourceArt ? Duration.zero : delayFor(depth) + perTile,
      );
    }
  }

  /// Deterministic decorative tile colours per level, never repeating a
  /// neighbour's colour (V5 look; colour carries no rule, GDD §19).
  Map<GridPosition, int> _decor(String levelId, Board board) {
    final colours = _style.tileBodies.length;
    var seed = 0x811C9DC5;
    for (final unit in levelId.codeUnits) {
      seed = ((seed ^ unit) * 0x01000193) & 0xFFFFFFFF;
    }
    final index = <GridPosition, int>{};
    for (final p in board.positions) {
      var h = (seed ^ (p.row * 7919 + p.col * 104729)) & 0xFFFFFFFF;
      h = ((h ^ (h >> 13)) * 0x5BD1E995) & 0xFFFFFFFF;
      var i = (h ^ (h >> 15)) % colours;
      final taken = {
        index[GridPosition(p.row - 1, p.col)],
        index[GridPosition(p.row, p.col - 1)],
      };
      while (taken.contains(i)) {
        i = (i + 1) % colours;
      }
      index[p] = i;
    }
    return index;
  }
}
