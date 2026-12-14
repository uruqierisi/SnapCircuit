import 'dart:math' as math;

import 'package:snap_circuit/game/economy/daily_reward.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/economy/power_spin.dart';
import 'package:snap_circuit/game/economy/wallet.dart';
import 'package:snap_circuit/game/progression/player_rewards.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/spin_state.dart';

/// Daily Power Spin rules (Phase 17, D-072). [spin] samples the section
/// with the injected [math.Random], pays it and records it in one state
/// change. The wheel animation only shows the saved
/// [SpinState.lastSection]: stopping it early or relaunching the app can
/// never change or repeat the outcome.
extension PlayerSpin on PlayerState {
  PlayerOutcome spin(
    PowerSpinConfig wheel,
    EconomyConfig config,
    int today,
    math.Random random, {
    required int nowMs,
  }) {
    if (!rewards.spin.canSpin(today)) {
      return const PlayerRejected(PlayerRejection.spinUsed);
    }
    final index = wheel.sectionFor(random.nextInt(wheel.totalWeight));
    final id = 'spin:$today';
    final paid = _pay(wheel.sections[index].prize, id, config, nowMs);
    return PlayerUpdated(
      paid.copyWith(
        rewards: paid.rewards.copyWith(
          spin: SpinState(
            lastDay: today,
            lastSection: index,
            spins: rewards.spin.spins + 1,
          ),
        ),
      ),
    );
  }

  PlayerState _pay(
    SpinPrize prize,
    String id,
    EconomyConfig config,
    int nowMs,
  ) {
    switch (prize) {
      case SpinGift(:final reward):
        return grant(reward, id, CoinReason.powerSpin, config, nowMs);
      case SpinLives(:final coinsIfFull):
        final refreshed = refreshLives(config, nowMs: nowMs);
        if (refreshed.lives.count >= config.maxLives) {
          return refreshed.grant(
            DailyCoins(coinsIfFull),
            id,
            CoinReason.powerSpin,
            config,
            nowMs,
          );
        }
        return refreshed.copyWith(
          lives: refreshed.lives.refill(config.maxLives),
        );
      case SpinCrate(:final crate):
        var next = this;
        for (final (i, reward) in crate.contents.indexed) {
          next = next.grant(
            reward,
            '$id:$i',
            CoinReason.powerSpin,
            config,
            nowMs,
          );
        }
        return next;
    }
  }
}
