/// Difficulty class of a level (GDD §9 campaign table).
enum Difficulty {
  tutorial,
  easy,
  medium,
  hard,
  advanced,
  expert;

  /// Parses a [name]. Throws a [FormatException] for unknown names.
  static Difficulty fromName(String name) {
    for (final d in values) {
      if (d.name == name) return d;
    }
    throw FormatException('Unknown difficulty', name);
  }
}
