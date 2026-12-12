import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/levels/levels.dart';

void main() {
  test('budgets add slack by difficulty and never undercut the cost', () {
    const expected = {
      Difficulty.tutorial: 6,
      Difficulty.easy: 5,
      Difficulty.medium: 4,
      Difficulty.hard: 3,
      Difficulty.advanced: 3,
      Difficulty.expert: 2,
    };
    for (final MapEntry(key: d, value: slack) in expected.entries) {
      expect(
        MoveBudgetPolicy.budgetFor(10, d, costIsProvenMinimum: true),
        10 + slack,
      );
    }
    expect(
      MoveBudgetPolicy.budgetFor(
        10,
        Difficulty.expert,
        costIsProvenMinimum: false,
      ),
      13,
    );
  });

  test('stars are ordered, reachable and inside the budget', () {
    for (final d in Difficulty.values) {
      for (final proven in [true, false]) {
        for (var cost = 0; cost < 40; cost++) {
          final stars = MoveBudgetPolicy.starsFor(
            cost,
            d,
            costIsProvenMinimum: proven,
          );
          final budget = MoveBudgetPolicy.budgetFor(
            cost,
            d,
            costIsProvenMinimum: proven,
          );
          expect(stars.three, greaterThanOrEqualTo(cost));
          expect(stars.three, lessThanOrEqualTo(stars.two));
          expect(stars.two, lessThanOrEqualTo(budget));
        }
      }
    }
  });

  test('star rating by moves used', () {
    const stars = StarThresholds(three: 5, two: 7);
    expect(stars.starsFor(0), 3);
    expect(stars.starsFor(5), 3);
    expect(stars.starsFor(6), 2);
    expect(stars.starsFor(7), 2);
    expect(stars.starsFor(8), 1);
    expect(stars, const StarThresholds(three: 5, two: 7));
    expect(stars.hashCode, const StarThresholds(three: 5, two: 7).hashCode);
    expect(stars.toString(), contains('5'));
  });

  test('names parse back to enums', () {
    for (final d in Difficulty.values) {
      expect(Difficulty.fromName(d.name), d);
    }
    expect(() => Difficulty.fromName('nope'), throwsFormatException);
  });
}
