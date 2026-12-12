import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/economy/lives_state.dart';

void main() {
  const max = 5;
  const regen = Duration(minutes: 30);
  final step = regen.inMilliseconds;

  LivesState refresh(LivesState s, int now) =>
      s.refresh(nowMs: now, max: max, regen: regen);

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
