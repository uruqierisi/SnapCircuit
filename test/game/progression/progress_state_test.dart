import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/progression/progress_state.dart';

void main() {
  test('wins unlock the next level and keep the best stars', () {
    var p = ProgressState.initial();
    expect(p.isUnlocked(1), isTrue);
    expect(p.isUnlocked(2), isFalse);
    p = p.recordWin(levelId: 'c001', levelNumber: 1, stars: 2, lastLevel: 3);
    expect(p.unlockedLevel, 2);
    p = p.recordWin(levelId: 'c001', levelNumber: 1, stars: 1, lastLevel: 3);
    expect(p.starsFor('c001'), 2);
    expect(p.unlockedLevel, 2, reason: 'replays never re-lock');
    p = p.recordWin(levelId: 'c003', levelNumber: 3, stars: 3, lastLevel: 3);
    expect(p.unlockedLevel, 3, reason: 'capped at the last level');
    expect(p.totalStars, 5);
    expect(p.starsFor('c002'), 0);
    expect(
      () => p.recordWin(levelId: 'x', levelNumber: 1, stars: 4, lastLevel: 3),
      throwsRangeError,
    );
  });

  test('attempt ids are unique and sequential', () {
    final (a, first) = ProgressState.initial().nextAttempt();
    final (_, second) = a.nextAttempt();
    expect((first, second), ('a1', 'a2'));
  });

  test('rejects invalid values', () {
    expect(() => ProgressState(unlockedLevel: 0), throwsArgumentError);
    expect(
      () => ProgressState(unlockedLevel: 1, attemptCounter: -1),
      throwsArgumentError,
    );
    expect(
      () => ProgressState(unlockedLevel: 1, bestStars: {'c001': 4}),
      throwsArgumentError,
    );
  });

  test('json is sorted and equality ignores map order', () {
    final a = ProgressState(unlockedLevel: 3, bestStars: {'b': 1, 'a': 2});
    final b = ProgressState(unlockedLevel: 3, bestStars: {'a': 2, 'b': 1});
    expect(a, b);
    expect(a.hashCode, b.hashCode);
    expect(a, isNot(ProgressState(unlockedLevel: 3, bestStars: {'a': 2})));
    expect((a.toJson()['bestStars']! as Map).keys, ['a', 'b']);
  });
}
