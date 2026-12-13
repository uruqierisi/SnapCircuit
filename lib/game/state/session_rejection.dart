/// Why a command was refused. Refusals never change the session.
enum SessionRejection {
  /// The command does not apply in the current phase.
  wrongPhase,

  /// The tile is locked.
  tileLocked,

  /// Rotating the tile changes nothing (cross or empty).
  tileFixed,

  /// No position on the board.
  outsideBoard,

  /// No normal moves left.
  noMovesLeft,

  /// Nothing to undo, or the latest entry is a booster barrier.
  nothingToUndo,

  /// A non-positive move grant.
  invalidAmount,

  /// A replacement board that changes tile types or locks, is unchanged,
  /// or is already solved (Shuffle).
  invalidBoard,
}
