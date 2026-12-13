import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/economy/lives_state.dart';

void main() {
  const max = 5;
  // The shipped interval (D-060): 3 minutes per life.
  final regen = EconomyConfig.standard.lifeRegen;
  final step = regen.inMilliseconds;

  LivesState refresh(LivesState s, int now) =>
      s.refresh(nowMs: now, max: max, regen: regen);

  test('one life every 3 minutes; a full refill from zero takes 15', () {
    expect(regen, const Duration(minutes: 3));
    const empty = LivesState(count: 0, regenAnchorMs: 0);
    final minute = const Duration(minutes: 1).inMilliseconds;
    expect(refresh(empty, 3 * minute - 1).count, 0);
    expect(refresh(empty, 3 * minute).count, 1);
    expect(refresh(empty, 14 * minute).count, 4);
    expect(refresh(empty, 15 * minute), const LivesState(count: max));
    // Regeneration stops at five: hours later the count is still five.
    expect(refresh(empty, 600 * minute), const LivesState(count: max));
  });

  test('a save anchored under the old 30-minute rule regenerates at 3', () {
    // Saved 20 minutes into a 30-minute wait with 2 lives: the new rule
    // credits six intervals, which fills the remaining three lives.
    final minute = const Duration(minutes: 1).inMilliseconds;
    const old = LivesState(count: 2, regenAnchorMs: 0);
    expect(refresh(old, 20 * minute), const LivesState(count: max));
    // Five minutes in: one life, and the next arrives at minute 6.
    final partial = refresh(old, 5 * minute);
    expect(partial, LivesState(count: 3, regenAnchorMs: 3 * minute));
    expect(
      partial.millisUntilNext(nowMs: 5 * minute, max: max, regen: regen),
      minute,
    );
  });

  test('full lives have no timer', () {
    const full = LivesState.full(max);
    expect(refresh(full, 1000), const LivesState(count: max));
    expect(full.millisUntilNext(nowMs: 0, max: max, regen: regen), isNull);
  });

  test('spending starts the timer; regeneration adds whole intervals', () {
    final spent = const LivesState.full(max).spend(nowMs: 1000, max: max)!;
    expect(spent, const LivesState(count: 4, regenAnchorMs: 1000));
    expect(refresh(spent, 1000 + step - 1).count, 4);
    expect(
      spent.millisUntilNext(nowMs: 1000 + step - 1, max: max, regen: regen),
      1,
    );
    final one = refresh(spent, 1000 + step);
    expect(one, const LivesState(count: max));
  });

  test('keeps the remainder of a partial interval', () {
    const low = LivesState(count: 1, regenAnchorMs: 0);
    final later = refresh(low, 2 * step + 500);
    expect(later, LivesState(count: 3, regenAnchorMs: 2 * step));
    expect(refresh(low, 100 * step), const LivesState(count: max));
  });

  test('a second spend keeps the running timer', () {
    const four = LivesState(count: 4, regenAnchorMs: 50);
    expect(
      four.spend(nowMs: 900, max: max),
      const LivesState(count: 3, regenAnchorMs: 50),
    );
    expect(const LivesState(count: 0).spend(nowMs: 0, max: max), isNull);
  });

  test('a clock moved backwards never grants lives', () {
    const low = LivesState(count: 2, regenAnchorMs: 10 * 3600000);
    final back = refresh(low, 1000);
    expect(back, const LivesState(count: 2, regenAnchorMs: 1000));
  });

  test('a missing anchor while not full restarts the timer', () {
    expect(
      refresh(const LivesState(count: 3), 777),
      const LivesState(count: 3, regenAnchorMs: 777),
    );
    expect(
      const LivesState(count: 3)
          .millisUntilNext(nowMs: 0, max: max, regen: regen),
      isNull,
    );
    expect(
      const LivesState(
        count: 3,
        regenAnchorMs: 0,
      ).millisUntilNext(nowMs: 10 * step, max: max, regen: regen),
      0,
    );
  });

  test('refill and single gains', () {
    const low = LivesState(count: 1, regenAnchorMs: 5);
    expect(low.refill(max), const LivesState(count: max));
    expect(low.gainOne(max: max), const LivesState(count: 2, regenAnchorMs: 5));
    expect(
      const LivesState(count: 4, regenAnchorMs: 5).gainOne(max: max),
      const LivesState(count: max),
    );
    expect(low.toJson(), {'count': 1, 'regenAnchorMs': 5});
    expect(low.hashCode, const LivesState(count: 1, regenAnchorMs: 5).hashCode);
    expect(low.toString(), contains('1'));
  });
}
