import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/feel/signature_moment.dart';

/// Phase 18F §9: one primary moment by a fixed priority, honest claims.
void main() {
  WinFacts facts({
    int stars = 3,
    int movesUsed = 10,
    int movesLeft = 4,
    int boosters = 0,
    int undos = 0,
    int shuffles = 0,
    int? minimum,
    bool difficult = false,
    bool surge = false,
    int stage = 0,
    bool advanced = false,
  }) => WinFacts(
    stars: stars,
    movesUsed: movesUsed,
    movesLeft: movesLeft,
    boostersUsed: boosters,
    undosUsed: undos,
    shufflesUsed: shuffles,
    minimumMoves: minimum,
    difficult: difficult,
    surge: surge,
    streakStage: stage,
    streakAdvanced: advanced,
  );

  test('an ordinary clean win gets no primary praise, only a detail', () {
    final p = SignatureMoments.pick(facts());
    expect(p.primary, isNull);
    expect(p.secondary, [SignatureMoment.cleanCircuit]);
  });

  test('a helped ordinary win earns nothing', () {
    expect(SignatureMoments.pick(facts(boosters: 1)).all, isEmpty);
    expect(SignatureMoments.pick(facts(undos: 1)).all, isEmpty);
    expect(SignatureMoments.pick(facts(shuffles: 1)).all, isEmpty);
  });

  test('PERFECT only with a proven minimum met exactly, unhelped', () {
    expect(
      SignatureMoments.pick(facts(minimum: 10)).primary,
      SignatureMoment.perfect,
    );
    // Not proven: never claimed.
    expect(
      SignatureMoments.earned(facts()),
      isNot(contains(SignatureMoment.perfect)),
    );
    // One move more than the minimum.
    expect(
      SignatureMoments.earned(facts(minimum: 9)),
      isNot(contains(SignatureMoment.perfect)),
    );
    // A booster may turn tiles without moves: no claim.
    expect(
      SignatureMoments.earned(facts(minimum: 10, boosters: 1)),
      isNot(contains(SignatureMoment.perfect)),
    );
  });

  test('CLUTCH on the final move, even with help', () {
    final p = SignatureMoments.pick(facts(movesLeft: 0, boosters: 1));
    expect(p.primary, SignatureMoment.clutch);
  });

  test('ON FIRE at the third and OVERCHARGED at the fifth qualifying win', () {
    expect(
      SignatureMoments.pick(facts(stage: 3, advanced: true)).primary,
      SignatureMoment.onFire,
    );
    expect(
      SignatureMoments.pick(facts(stage: 5, advanced: true)).primary,
      SignatureMoment.overcharged,
    );
    // A replay that leaves the streak alone does not repeat the praise.
    expect(SignatureMoments.pick(facts(stage: 3)).primary, isNull);
    expect(
      SignatureMoments.pick(facts(stage: 4, advanced: true)).primary,
      isNull,
    );
  });

  test('BRILLIANT needs a difficult level and three stars', () {
    expect(
      SignatureMoments.pick(facts(difficult: true)).primary,
      SignatureMoment.brilliant,
    );
    expect(
      SignatureMoments.earned(facts(difficult: true, stars: 2)),
      isNot(contains(SignatureMoment.brilliant)),
    );
  });

  test('priority: one primary, at most two details, in order', () {
    final p = SignatureMoments.pick(
      facts(
        minimum: 10,
        movesLeft: 0,
        surge: true,
        difficult: true,
        stage: 5,
        advanced: true,
      ),
    );
    expect(p.primary, SignatureMoment.overcharged);
    // Phase 18F.1 §9.1 order: OVERCHARGE, CLUTCH, PERFECT, POWER SURGE.
    expect(p.secondary, [SignatureMoment.clutch, SignatureMoment.perfect]);
    expect(p.secondary.length, lessThanOrEqualTo(MomentPick.maxSecondary));
  });

  test('CLUTCH outranks PERFECT and POWER SURGE (Phase 18F.1 §9.1)', () {
    final p = SignatureMoments.pick(
      facts(movesUsed: 10, minimum: 10, movesLeft: 0, surge: true),
    );
    expect(p.primary, SignatureMoment.clutch);
    expect(p.secondary, [SignatureMoment.perfect, SignatureMoment.powerSurge]);
    expect(SignatureMoment.values.take(5), [
      SignatureMoment.overcharged,
      SignatureMoment.clutch,
      SignatureMoment.perfect,
      SignatureMoment.powerSurge,
      SignatureMoment.brilliant,
    ]);
  });

  test('PERFECT is no feat on a trivial board: the minimum must be at '
      'least ${SignatureMoments.perfectFloor} moves', () {
    final tiny = SignatureMoments.pick(facts(movesUsed: 1, minimum: 1));
    expect(tiny.primary, isNull);
    expect(tiny.secondary, [SignatureMoment.cleanCircuit]);
    const floor = SignatureMoments.perfectFloor;
    expect(
      SignatureMoments.pick(facts(movesUsed: floor - 1, minimum: floor - 1))
          .primary,
      isNull,
    );
    expect(
      SignatureMoments.pick(facts(movesUsed: floor, minimum: floor)).primary,
      SignatureMoment.perfect,
    );
  });
}
