/// Where an attempt is in its life cycle (TDD §4).
///
/// Transitions:
/// ```
/// Playing ⇄ Paused
/// Playing → Won | OutOfMoves        (after a rotation; win checked first)
/// OutOfMoves → Playing              (undo refund or extra moves)
/// OutOfMoves → Failed               (finalised: costs one life, once)
/// Playing | Paused | OutOfMoves → Failed | Abandoned (leave the level)
/// ```
/// Won, Failed and Abandoned are terminal.
sealed class SessionPhase {
  const SessionPhase();

  bool get isTerminal => switch (this) {
    Won() || Failed() || Abandoned() => true,
    Playing() || Paused() || OutOfMoves() => false,
  };

  /// Stable name used in saves.
  String get code;
}

final class Playing extends SessionPhase {
  const Playing();
  @override
  String get code => 'playing';
}

final class Paused extends SessionPhase {
  const Paused();
  @override
  String get code => 'paused';
}

/// Moves ran out without a win; recovery is still possible.
final class OutOfMoves extends SessionPhase {
  const OutOfMoves();
  @override
  String get code => 'outOfMoves';
}

/// Every required receiver is powered.
final class Won extends SessionPhase {
  const Won(this.stars);

  /// 1–3, from the level's thresholds and the normal moves used.
  final int stars;
  @override
  String get code => 'won';
}

/// The attempt failed after meaningful play: costs exactly one life.
final class Failed extends SessionPhase {
  const Failed();
  @override
  String get code => 'failed';
}

/// Left before any meaningful action: costs nothing.
final class Abandoned extends SessionPhase {
  const Abandoned();
  @override
  String get code => 'abandoned';
}
