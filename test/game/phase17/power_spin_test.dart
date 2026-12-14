import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/boosters/booster_inventory.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/economy/lives_state.dart';
import 'package:snap_circuit/game/economy/power_spin.dart';
import 'package:snap_circuit/game/economy/wallet.dart';
import 'package:snap_circuit/game/progression/player_spin.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/progress_state.dart';
import 'package:snap_circuit/game/progression/spin_state.dart';

/// Always draws [value].
final class _Fixed implements math.Random {
  _Fixed(this.value);
  final int value;
  @override
  int nextInt(int max) => value;
  @override
  double nextDouble() => 0;
  @override
  bool nextBool() => false;
}

void main() {
  const wheel = PowerSpinConfig.standard;
  const config = EconomyConfig.standard;
  const today = 20800;

  PlayerState player({int lives = 5}) => PlayerState(
    progress: ProgressState(unlockedLevel: 30),
    wallet: Wallet(balance: 0),
    lives: LivesState(count: lives, regenAnchorMs: lives < 5 ? 0 : null),
  );

  PlayerState updated(PlayerOutcome o) => (o as PlayerUpdated).state;

  test('eight sections whose published chances add up to 100 %', () {
    expect(wheel.sections, hasLength(8));
    final total = [for (var i = 0; i < 8; i++) wheel.chance(i)]
        .fold(0.0, (a, b) => a + b);
    expect(total, closeTo(1, 1e-9));
    expect(wheel.sectionFor(0), 0);
    expect(wheel.sectionFor(wheel.totalWeight - 1), 7);
    expect(() => wheel.sectionFor(wheel.totalWeight), throwsRangeError);
  });

  test('every roll lands on a paying section', () {
    for (var roll = 0; roll < wheel.totalWeight; roll++) {
      final p = updated(
        player(lives: 2).spin(wheel, config, today, _Fixed(roll), nowMs: 1),
      );
      final before = player(lives: 2);
      final gained =
          p.wallet.balance > before.wallet.balance ||
          p.lives.count > before.lives.count ||
          p.inventory != before.inventory;
      expect(gained, isTrue, reason: 'roll $roll');
      expect(p.rewards.spin.lastSection, wheel.sectionFor(roll));
    }
  });

  test('one spin per local day; rollback and replays are refused', () {
    final spun = updated(
      player().spin(wheel, config, today, _Fixed(0), nowMs: 1),
    );
    expect(spun.wallet.balance, 40);
    expect(
      spun.rewards.spin,
      const SpinState(lastDay: today, lastSection: 0, spins: 1),
    );
    for (final day in [today, today - 3]) {
      expect(
        (spun.spin(
          wheel,
          config,
          day,
          _Fixed(0),
          nowMs: 2,
        ) as PlayerRejected).reason,
        PlayerRejection.spinUsed,
      );
    }
    final tomorrow = updated(
      spun.spin(wheel, config, today + 1, _Fixed(0), nowMs: 3),
    );
    expect(tomorrow.wallet.balance, 80);
    expect(tomorrow.rewards.spin.spins, 2);
  });

  test('life refill tops lives up, or pays coins when they are full', () {
    const lifeRoll = 25 + 15 + 15; // first roll of section 3
    expect(wheel.sections[3].prize, isA<SpinLives>());
    final low = updated(
      player(lives: 1).spin(wheel, config, today, _Fixed(lifeRoll), nowMs: 1),
    );
    expect(low.lives.count, 5);
    expect(low.wallet.balance, 0);
    final full = updated(
      player().spin(wheel, config, today, _Fixed(lifeRoll), nowMs: 1),
    );
    expect(full.wallet.balance, 40);
  });

  test('the crate pays its published contents', () {
    final p = updated(
      player().spin(
        wheel,
        config,
        today,
        _Fixed(wheel.totalWeight - 1),
        nowMs: 1,
      ),
    );
    expect(p.wallet.balance, 60);
    expect(p.inventory, isNot(BoosterInventory.empty));
  });

  test('a seeded random wheel matches the published odds', () {
    final random = math.Random(7);
    final hits = List.filled(8, 0);
    const n = 100000;
    for (var i = 0; i < n; i++) {
      hits[wheel.sectionFor(random.nextInt(wheel.totalWeight))]++;
    }
    for (var i = 0; i < 8; i++) {
      expect(hits[i] / n, closeTo(wheel.chance(i), 0.01));
    }
  });

  test('spin state json is strict', () {
    const s = SpinState(lastDay: 3, lastSection: 2, spins: 4);
    expect(SpinState.fromJson(s.toJson()), s);
    expect(
      () => SpinState.fromJson({'lastDay': 3, 'lastSection': null, 'spins': 1}),
      throwsFormatException,
    );
    expect(
      () => SpinState.fromJson({
        'lastDay': null,
        'lastSection': null,
        'spins': -1,
      }),
      throwsFormatException,
    );
  });
}
