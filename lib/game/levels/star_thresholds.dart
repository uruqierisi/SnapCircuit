/// Normal moves allowed for each star rating (GDD §10).
///
/// A win using at most [three] moves earns 3 stars, at most [two] earns 2,
/// any other win earns 1. Booster use never lowers the rating by itself:
/// only normal moves count.
final class StarThresholds {
  const StarThresholds({required this.three, required this.two});

  final int three;
  final int two;

  /// Stars for a win that used [movesUsed] normal moves.
  int starsFor(int movesUsed) {
    if (movesUsed <= three) return 3;
    if (movesUsed <= two) return 2;
    return 1;
  }

  @override
  bool operator ==(Object other) =>
      other is StarThresholds && other.three == three && other.two == two;

  @override
  int get hashCode => Object.hash(three, two);

  @override
  String toString() => 'StarThresholds(3★ ≤ $three, 2★ ≤ $two)';
}
