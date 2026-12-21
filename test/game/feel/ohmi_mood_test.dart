import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/feel/connection_tier.dart';
import 'package:snap_circuit/game/feel/ohmi_mood.dart';

void main() {
  OhmiMove move(ConnectionTier t, {int left = 10, int budget = 20}) =>
      OhmiMove(t, movesLeft: left, budget: budget);

  test('a long connection pleases Ohmi briefly, then a cooldown', () {
    var s = OhmiState.start(0);
    s = s.react(move(ConnectionTier.long), 1);
    expect(s.mood, OhmiMood.pleased);
    expect(s.at(1 + OhmiState.reaction).mood, OhmiMood.idle);
    // Inside the cooldown a second long connection gets no reaction.
    s = s.at(3).react(move(ConnectionTier.long), 3);
    expect(s.mood, OhmiMood.idle);
    // After it, it does again.
    s = s.react(move(ConnectionTier.long), 6);
    expect(s.mood, OhmiMood.pleased);
  });

  test('small tiles never interrupt; several devices always delight', () {
    var s = OhmiState.start(0).react(move(ConnectionTier.small), 1);
    expect(s.mood, OhmiMood.idle);
    s = s.react(move(ConnectionTier.long), 1.5);
    s = s.react(move(ConnectionTier.multi), 2);
    expect(s.mood, OhmiMood.delighted);
  });

  test('stillness turns to thinking; any move ends it', () {
    var s = OhmiState.start(0);
    expect(s.at(OhmiState.thinkAfter - 0.1).mood, OhmiMood.idle);
    s = s.at(OhmiState.thinkAfter);
    expect(s.mood, OhmiMood.thinking);
    s = s.react(move(ConnectionTier.none), 9);
    expect(s.mood, OhmiMood.idle);
  });

  test('few moves left: worried, and it stays until the attempt ends', () {
    expect(OhmiState.lowMoves(10), 2);
    expect(OhmiState.lowMoves(20), 4);
    expect(OhmiState.lowMoves(40), 5);
    var s = OhmiState.start(0).react(move(ConnectionTier.none, left: 4), 1);
    expect(s.mood, OhmiMood.worried);
    // Worried Ohmi watches the moves, never drifts into thinking.
    expect(s.at(30).mood, OhmiMood.worried);
    // A good connection still shows, then the worry returns.
    s = s.react(move(ConnectionTier.multi, left: 3), 31);
    expect(s.mood, OhmiMood.delighted);
    expect(s.at(31 + OhmiState.reaction).mood, OhmiMood.worried);
  });

  test('a last-move win surprises; an early win delights', () {
    final s = OhmiState.start(0);
    expect(s.react(const OhmiSolved(movesLeft: 0), 5).mood, OhmiMood.surprised);
    expect(s.react(const OhmiSolved(movesLeft: 3), 5).mood, OhmiMood.delighted);
    // Even straight after another reaction (no cooldown for a solve).
    final busy = s.react(move(ConnectionTier.multi), 5);
    expect(
      busy.react(const OhmiSolved(movesLeft: 0), 5.1).mood,
      OhmiMood.surprised,
    );
  });

  test('a streak of three or more energizes Ohmi at rest', () {
    expect(OhmiState.start(0, streakStage: 2).mood, OhmiMood.idle);
    final s = OhmiState.start(0, streakStage: 3);
    expect(s.mood, OhmiMood.energized);
    expect(
      s.react(move(ConnectionTier.long), 1).at(3).mood,
      OhmiMood.energized,
    );
  });

  test('a new energy identity makes Ohmi wide-eyed, briefly', () {
    final s = OhmiState.start(0).react(const OhmiDiscovery(), 1);
    expect(s.at(1.5).mood, OhmiMood.surprised);
    expect(s.at(1 + OhmiState.reaction + 0.1).mood, OhmiMood.idle);
  });
}
