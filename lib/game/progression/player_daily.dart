import 'package:snap_circuit/game/economy/daily_reward.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/economy/wallet.dart';
import 'package:snap_circuit/game/levels/level_definition.dart';
import 'package:snap_circuit/game/progression/daily_state.dart';
import 'package:snap_circuit/game/progression/player_rewards.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/state/game_session.dart';

/// Where the daily systems stand on a local day.
typedef DailyStatus = ({
  /// Step of the cycle the next claim pays (0…6).
  int step,

  /// What that claim pays.
  DailyReward reward,
  bool canClaim,

  /// Lit bolts of the Voltage Streak (0…window).
  int voltage,
  int window,

  /// Whether today's challenge reward is still available.
  bool challengeOpen,
});

/// Daily rewards, Voltage Streak and daily challenge rules (Phase 9,
/// D-061). Days are local calendar day numbers ([LocalDay]) supplied by
/// the app. Each payment has a transaction id per day, so it applies once
/// however often it is retried.
///
/// Nothing here punishes absence (GDD §14, §17): a missed day never
/// resets the reward cycle; the Voltage Streak only counts recent active
/// days, so returning starts lighting bolts again at once.
extension PlayerDaily on PlayerState {
  DailyStatus dailyStatus(EconomyConfig config, int today) {
    final cycle = config.dailyRewards;
    final step = daily.claims % cycle.length;
    final last = daily.lastClaimDay;
    return (
      step: step,
      reward: cycle[step],
      canClaim: last == null || today > last,
      voltage: daily.voltage(today, config.voltageWindowDays),
      window: config.voltageWindowDays,
      challengeOpen: daily.challengeDay != today,
    );
  }

  /// Claims today's daily reward, and the Full Voltage bonus when this
  /// claim lights every bolt. A booster that would overflow the inventory
  /// is paid as its coin price instead.
  PlayerOutcome claimDaily(
    EconomyConfig config,
    int today, {
    required int nowMs,
  }) {
    final status = dailyStatus(config, today);
    if (!status.canClaim) {
      return const PlayerRejected(PlayerRejection.dailyClaimed);
    }
    var next = grant(
      status.reward,
      'daily:$today',
      CoinReason.dailyReward,
      config,
      nowMs,
    );
    next = next._active(config, today);
    next = next.copyWith(
      daily: next.daily.copyWith(claims: daily.claims + 1, lastClaimDay: today),
    );
    return PlayerUpdated(next._voltageBonus(config, today, nowMs));
  }

  /// Pays the daily challenge reward for [day], once per day.
  PlayerOutcome winChallenge(
    EconomyConfig config,
    int day, {
    required int nowMs,
  }) {
    if (daily.challengeDay == day) {
      return const PlayerRejected(PlayerRejection.challengeDone);
    }
    var next = credit(
      'challenge:$day',
      config.dailyChallengeCoins,
      CoinReason.dailyChallenge,
      nowMs,
    )._active(config, day);
    next = next.copyWith(
      daily: next.daily.copyWith(
        challengeDay: day,
        challengeWins: daily.challengeWins + 1,
      ),
    );
    return PlayerUpdated(next._voltageBonus(config, day, nowMs));
  }

  /// Starts an attempt at daily challenge [level] (any day's, so a saved
  /// one resumes after midnight). Free and needs no life: the challenge
  /// is a daily bonus, not a campaign gate.
  PlayerOutcome startChallenge(LevelDefinition level) {
    if (DailyIds.dayOf(level.id) == null) {
      return const PlayerRejected(PlayerRejection.levelLocked);
    }
    if (active != null) {
      return const PlayerRejected(PlayerRejection.attemptInProgress);
    }
    final (progressed, attemptId) = progress.nextAttempt();
    return PlayerUpdated(
      copyWith(
        progress: progressed,
        active: GameSession.start(
          levelId: level.id,
          attemptId: attemptId,
          puzzle: level.puzzle,
          moveBudget: level.moveBudget,
          stars: level.stars,
        ),
      ),
    );
  }

  PlayerState _active(EconomyConfig config, int day) => copyWith(
    daily: daily.copyWith(
      activeDays: daily.activeWith(day, config.voltageWindowDays),
    ),
  );

  /// Pays [EconomyConfig.voltageBonusCoins] when every bolt is lit, at
  /// most once per window.
  PlayerState _voltageBonus(EconomyConfig config, int today, int nowMs) {
    final window = config.voltageWindowDays;
    if (daily.voltage(today, window) < window) return this;
    final last = daily.voltageBonusDay;
    if (last != null && today - last < window) return this;
    return credit(
      'voltage:$today',
      config.voltageBonusCoins,
      CoinReason.dailyReward,
      nowMs,
    ).copyWith(daily: daily.copyWith(voltageBonusDay: today));
  }
}
