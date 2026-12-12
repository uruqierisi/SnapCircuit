import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import 'package:snap_circuit/game/board/board_layout.dart';
import 'package:snap_circuit/game/board/circuit_board_game.dart';
import 'package:snap_circuit/game/board/power_view.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';
import 'package:snap_circuit/game/state/game_session.dart';

/// The Flame board plus a screen-reader layer: one semantics node per tile,
/// placed with the same [BoardLayout] the game uses (DESIGN_SYSTEM §10).
class BoardView extends StatelessWidget {
  const BoardView({
    required this.game,
    required this.session,
    required this.power,
    super.key,
  });

  static const Key gameKey = Key('board.game');

  final CircuitBoardGame game;
  final GameSession? session;
  final PowerView? power;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final s = session;
        final layout = s == null
            ? null
            : BoardLayout.fit(
                width: constraints.maxWidth,
                height: constraints.maxHeight,
                rows: s.puzzle.board.rows,
                cols: s.puzzle.board.cols,
                terminalSides: {
                  for (final x in s.puzzle.sources) x.anchor.side,
                  for (final x in s.puzzle.receivers) x.anchor.side,
                },
              );
        return Stack(
          children: [
            Positioned.fill(
              child: GameWidget<CircuitBoardGame>(key: gameKey, game: game),
            ),
            if (s != null && layout != null)
              for (final p in s.puzzle.board.positions)
                Positioned.fromRect(
                  rect: layout.tileRect(p),
                  child: IgnorePointer(
                    child: Semantics(
                      label: tileLabel(
                        s.puzzle.board.tileAt(p),
                        p,
                        power?.at(p) ?? TilePower.off,
                      ),
                      button: true,
                      onTap: () => game.tapCell(p),
                      child: const SizedBox.expand(),
                    ),
                  ),
                ),
          ],
        );
      },
    );
  }

  /// "Corner tile, row 2 column 3, powered, locked".
  static String tileLabel(Tile tile, GridPosition p, TilePower power) {
    final kind = switch (tile.type) {
      TileType.straight => 'Straight tile',
      TileType.corner => 'Corner tile',
      TileType.tee => 'T-junction tile',
      TileType.cross => 'Cross tile',
      TileType.empty => 'Empty cell',
    };
    final state = power.shorted
        ? 'short circuit'
        : power.isPowered
        ? 'powered'
        : 'unpowered';
    return '$kind, row ${p.row + 1} column ${p.col + 1}, $state'
        '${tile.locked ? ', locked' : ''}';
  }
}
