/// The five boosters (GDD §12). Behaviour arrives in Phase 7; level data
/// already refers to them by [code].
enum BoosterType {
  hammer('hammer'),
  hint('hint'),
  undo('undo'),
  shuffle('shuffle'),
  freeTurn('freeTurn');

  const BoosterType(this.code);

  /// Stable identifier used in level files and saves.
  final String code;

  /// Parses a [code]. Throws a [FormatException] for unknown codes.
  static BoosterType fromCode(String code) {
    for (final type in values) {
      if (type.code == code) return type;
    }
    throw FormatException('Unknown booster', code);
  }
}
