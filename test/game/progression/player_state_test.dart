import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/economy/lives_state.dart';
import 'package:snap_circuit/game/levels/campaign.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/progress_state.dart';
import 'package:snap_circuit/game/state/session_phase.dart';

import 'player_fixtures.dart';

void main() {
  const config = EconomyConfig.standard;
  final campaign = smallCampaign();
  final fresh = PlayerState.initial(config, nowMs: 0);

  PlayerState updated(PlayerOutcome outcome) => switch (outcome) {
    PlayerUpdated(:final state) => state,
    PlayerRejected(:final reason) => fail('rejected: $reason'),
  };

  PlayerRejection rejected(PlayerOutcome outcome) => switch (outcome) {
    PlayerRejected(:final reason) => reason,
    PlayerUpdated() => fail('unexpectedly updated'),
  };

  PlayerState started(PlayerState p, int level, {int now = 0}) =>
      updated(p.startLevel(campaign, level, config, nowMs: now));

  test('a new player has the starting coins, full lives, level 1', () {
    expect(fresh.wallet.balance, 200);
    expect(fresh.wallet.hasApplied('start'), isTrue);
    expect(fresh.lives.count, 5);
    expect(fresh.progress.unlockedLevel, 1);
    expect(fresh.active, isNull);
  });

  test('starting costs nothing and creates a unique attempt', () {
    final p = started(fresh, 1);
    expect(p.lives.count, 5);
    expect(p.wallet.balance, 200);
    expect(p.active?.attemptId, 'a1');
    expect(p.active?.levelId, 'c001');
    expect(
      rejected(p.startLevel(campaign, 1, config, nowMs: 0)),
      PlayerRejection.attemptInProgress,
    );
  });

  test('locked or unknown levels cannot start', () {
    expect(
      rejected(fresh.startLevel(campaign, 2, config, nowMs: 0)),
      PlayerRejection.levelLocked,
    );
    expect(
      rejected(fresh.startLevel(campaign, 9, config, nowMs: 0)),
      PlayerRejection.levelLocked,
    );
  });

  test('a win pays once, records stars and unlocks the next level', () {
    final p = started(fresh, 1);
    final won = playWitness(p.active!, campaign.levels[0]);
    expect(won.phase, isA<Won>());
    final withWin = updated(p.updateSession(won));
    final outcome = withWin.settle(campaign, config, nowMs: 5);
    final settled = updated(outcome);
    final settlement = (outcome as PlayerUpdated).settlement! as SettledWin;
    expect(settlement.stars, 3);
    expect(settlement.coins, 40);
    expect(settled.wallet.balance, 240);
    expect(settled.progress.starsFor('c001'), 3);
    expect(settled.progress.unlockedLevel, 2);
    expect(settled.active, isNull);
    // Settling again is impossible: the attempt is gone.
    expect(
      rejected(settled.settle(campaign, config, nowMs: 6)),
      PlayerRejection.nothingToSettle,
    );
  });

  test('a replay pays only new stars and never lowers the best', () {
    var p = started(fresh, 1);
    final out = waste(p.active!, 4);
    p = updated(p.updateSession(out));
    p = updated(p.updateSession(playWitness(p.active!, campaign.levels[0])));
    p = updated(p.settle(campaign, config, nowMs: 0));
    expect(p.progress.starsFor('c001'), lessThan(3));
    final firstBalance = p.wallet.balance;
    final firstStars = p.progress.starsFor('c001');

    p = started(p, 1);
    expect(p.active!.attemptId, 'a2');
    p = updated(p.updateSession(playWitness(p.active!, campaign.levels[0])));
    p = updated(p.settle(campaign, config, nowMs: 0));
    expect(p.progress.starsFor('c001'), 3);
    expect(p.wallet.balance, firstBalance + (3 - firstStars) * 10);

    final again = started(p, 1);
    final worse = updated(
      again.updateSession(
        playWitness(waste(again.active!, 4), campaign.levels[0]),
      ),
    );
    final after = updated(worse.settle(campaign, config, nowMs: 0));
    expect(after.progress.starsFor('c001'), 3);
    expect(after.wallet.balance, p.wallet.balance);
  });

  test('a failure costs exactly one life and starts the timer', () {
    var p = started(fresh, 1, now: 100);
    p = updated(p.updateSession(accepted(p.active!.leave())));
    expect(p.active!.phase, isA<Abandoned>());
    p = updated(p.settle(campaign, config, nowMs: 100));
    expect(p.lives.count, 5, reason: 'leaving before playing is free');

    p = started(p, 1, now: 200);
    final played = waste(p.active!, 1);
    p = updated(p.updateSession(accepted(played.leave())));
    final outcome = p.settle(campaign, config, nowMs: 300);
    expect((outcome as PlayerUpdated).settlement, isA<SettledFailure>());
    final failed = outcome.state;
    expect(failed.lives, const LivesState(count: 4, regenAnchorMs: 300));
    expect(
      rejected(failed.settle(campaign, config, nowMs: 301)),
      PlayerRejection.nothingToSettle,
    );
  });

  test('no lives blocks starting until one regenerates', () {
    final empty = PlayerState(
      progress: fresh.progress,
      wallet: fresh.wallet,
      lives: const LivesState(count: 0, regenAnchorMs: 0),
    );
    expect(
      rejected(empty.startLevel(campaign, 1, config, nowMs: 1)),
      PlayerRejection.noLives,
    );
    final later = started(empty, 1, now: config.lifeRegen.inMilliseconds);
    expect(later.lives.count, 1);
  });

  test('sessions of another attempt are refused', () {
    final p = started(fresh, 1);
    final other = started(
      PlayerState(
        progress: ProgressState(unlockedLevel: 1, attemptCounter: 7),
        wallet: fresh.wallet,
        lives: fresh.lives,
      ),
      1,
    );
    expect(
      rejected(p.updateSession(other.active!)),
      PlayerRejection.staleAttempt,
    );
    expect(
      rejected(fresh.updateSession(p.active!)),
      PlayerRejection.staleAttempt,
    );
    expect(
      rejected(p.settle(campaign, config, nowMs: 0)),
      PlayerRejection.nothingToSettle,
    );
  });

  test('a won attempt for a level missing from the campaign is refused', () {
    var p = started(fresh, 1);
    p = updated(p.updateSession(playWitness(p.active!, campaign.levels[0])));
    final without = Campaign(
      id: 'test',
      version: 2,
      levels: [campaign.levels[1]],
    );
    expect(
      rejected(p.settle(without, config, nowMs: 0)),
      PlayerRejection.staleAttempt,
    );
  });

  test('refreshLives credits regeneration', () {
    final low = PlayerState(
      progress: fresh.progress,
      wallet: fresh.wallet,
      lives: const LivesState(count: 3, regenAnchorMs: 0),
    );
    final step = config.lifeRegen.inMilliseconds;
    expect(low.refreshLives(config, nowMs: step).lives.count, 4);
  });
}
