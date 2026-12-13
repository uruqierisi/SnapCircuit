import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/boosters/booster_type.dart';
import 'package:snap_circuit/game/daily/daily_challenge.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/economy/lives_state.dart';
import 'package:snap_circuit/game/economy/wallet.dart';
import 'package:snap_circuit/game/levels/campaign.dart';
import 'package:snap_circuit/game/progression/daily_state.dart';
import 'package:snap_circuit/game/progression/player_boosters.dart';
import 'package:snap_circuit/game/progression/player_daily.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/progress_state.dart';
import 'package:snap_circuit/game/save/save_codec.dart';
import 'package:snap_circuit/game/state/session_phase.dart';

import 'player_fixtures.dart';

void main() {
  final base = Campaign.parse(
    File('assets/levels/campaign_v1.json').readAsStringSync(),
  );
  const config = EconomyConfig.standard;
  final day = LocalDay.of(2026, 12, 16);
  final puzzle = DailyChallenge.build(day, base);
  final campaign = base.withExtra(puzzle.level);

  PlayerState player({int lives = 5}) => PlayerState(
    progress: ProgressState(unlockedLevel: 30, bestStars: const {}),
    wallet: Wallet(balance: 100),
    lives: LivesState(count: lives, regenAnchorMs: lives < 5 ? 0 : null),
  );
  PlayerState updated(PlayerOutcome o) => (o as PlayerUpdated).state;

  test('ids round-trip and never look like campaign ids', () {
    expect(DailyIds.of(day), 'daily-2026-12-16');
    expect(DailyIds.dayOf(DailyIds.of(day)), day);
    expect(DailyIds.dayOf('c001'), isNull);
    expect(DailyIds.dayOf('daily-2026-02-30'), isNull);
    expect(LocalDay.parse('2026-12-16'), day);
    expect(campaign.byId(puzzle.level.id), same(puzzle.level));
    expect(campaign.byNumber(0), isNull);
    expect(campaign.levels.length, base.levels.length);
    final again = campaign.withExtra(puzzle.level);
    expect(again.extras.length, 1, reason: 'same id replaces');
  });

  test('the challenge starts free, even with no lives', () {
    final p = updated(player(lives: 0).startChallenge(puzzle.level));
    expect(p.active?.levelId, puzzle.level.id);
    expect(p.lives.count, 0);
    expect(
      (p.startChallenge(puzzle.level) as PlayerRejected).reason,
      PlayerRejection.attemptInProgress,
    );
    expect(
      (player().startChallenge(base.levels.first) as PlayerRejected).reason,
      PlayerRejection.levelLocked,
    );
  });

  test('a win pays the challenge reward once and leaves the campaign', () {
    var p = updated(player().startChallenge(puzzle.level));
    final won = playWitness(p.active!, puzzle.level);
    expect(won.phase, isA<Won>());
    p = updated(p.updateSession(won));
    final outcome = p.settle(campaign, config, nowMs: 9);
    final settled = updated(outcome);
    final s = (outcome as PlayerUpdated).settlement! as SettledWin;
    expect(s.coins, config.dailyChallengeCoins);
    expect(settled.wallet.balance, 100 + config.dailyChallengeCoins);
    expect(settled.progress.unlockedLevel, 30);
    expect(settled.progress.bestStars, isEmpty);
    expect(settled.daily.challengeDay, day);
    expect(settled.profile.stats.wins, 1);
    expect(settled.active, isNull);

    // Replaying the same day is allowed but pays nothing.
    var again = updated(settled.startChallenge(puzzle.level));
    again = updated(
      again.updateSession(playWitness(again.active!, puzzle.level)),
    );
    final second = again.settle(campaign, config, nowMs: 10);
    expect(((second as PlayerUpdated).settlement! as SettledWin).coins, 0);
    expect(second.state.wallet.balance, settled.wallet.balance);
  });

  test('losing the challenge costs no life', () {
    var p = updated(player(lives: 2).startChallenge(puzzle.level));
    final out = waste(p.active!, p.active!.moveBudget);
    p = updated(p.updateSession(accepted(out.finalizeFailure())));
    final settled = p.settle(campaign, config, nowMs: 9);
    expect((settled as PlayerUpdated).settlement, isA<SettledFailure>());
    expect(settled.state.lives.count, 2);
    expect(settled.state.profile.stats.failures, 1);
  });

  test('boosters follow campaign unlocks during the challenge', () {
    final p = updated(player().startChallenge(puzzle.level));
    expect(
      p.access(BoosterType.hint, campaign, config),
      isNot(isA<BoosterLocked>()),
    );
    final early = updated(
      PlayerState(
        progress: ProgressState(unlockedLevel: 1, bestStars: const {}),
        wallet: Wallet(balance: 100),
        lives: const LivesState.full(5),
      ).startChallenge(puzzle.level),
    );
    expect(
      early.access(BoosterType.hammer, campaign, config),
      isA<BoosterLocked>(),
    );
  });

  test('a saved challenge attempt resumes from the date alone', () {
    var p = updated(player().startChallenge(puzzle.level));
    p = updated(p.updateSession(waste(p.active!, 1)));
    final loaded = SaveCodec.decode(SaveCodec.encode(p), base);
    expect(loaded.discardedAttempt, isFalse);
    expect(loaded.state.active?.levelId, puzzle.level.id);
    expect(loaded.state.active?.movesUsed, 1);
  });
}
