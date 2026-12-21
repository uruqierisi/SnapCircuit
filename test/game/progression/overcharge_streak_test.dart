import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/boosters/booster_type.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/economy/overcharge_config.dart';
import 'package:snap_circuit/game/levels/campaign.dart';
import 'package:snap_circuit/game/progression/campaign_reset.dart';
import 'package:snap_circuit/game/progression/overcharge_state.dart';
import 'package:snap_circuit/game/progression/player_boosters.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/save/save_codec.dart';
import 'package:snap_circuit/game/state/session_phase.dart';

import '../../helpers/pump_app.dart';
import 'player_fixtures.dart';

/// Phase 18F §11.3: every OVERCHARGE streak rule, through the real
/// settlement (exactly once, saved with the win).
void main() {
  final campaign = bundledCampaign();
  const off = EconomyConfig.standard;
  const on = EconomyConfig(overcharge: OverchargeConfig(grantsEnabled: true));
  const day = 20800;

  PlayerState updated(PlayerOutcome o) => switch (o) {
    PlayerUpdated(:final state) => state,
    PlayerRejected(:final reason) => fail('rejected: $reason'),
  };

  (PlayerState, SettledWin) winLevel(
    PlayerState p,
    int n, {
    EconomyConfig config = off,
    int today = day,
    Campaign? c,
  }) {
    final cam = c ?? campaign;
    var s = updated(p.startLevel(cam, n, config, nowMs: 0));
    final won = playWitness(s.active!, cam.byNumber(n)!);
    expect(won.phase, isA<Won>());
    s = updated(s.updateSession(won));
    final out = s.settle(cam, config, nowMs: 1, day: today);
    return (updated(out), (out as PlayerUpdated).settlement! as SettledWin);
  }

  PlayerState loseLevel(PlayerState p, int n, {EconomyConfig config = off}) {
    var s = updated(p.startLevel(campaign, n, config, nowMs: 0));
    var g = waste(s.active!, 1);
    g = accepted(g.leave()); // left after a move: a failure
    expect(g.phase, isA<Failed>());
    s = updated(s.updateSession(g));
    return updated(s.settle(campaign, config, nowMs: 1, day: day));
  }

  PlayerState fresh() => PlayerState.initial(off, nowMs: 0);

  PlayerState winRun(int count, {EconomyConfig config = off}) {
    var p = fresh();
    for (var n = 1; n <= count; n++) {
      p = winLevel(p, n, config: config).$1;
    }
    return p;
  }

  test('first-time campaign wins grow the streak through five stages', () {
    var p = fresh();
    for (var n = 1; n <= 5; n++) {
      final (next, win) = winLevel(p, n);
      p = next;
      expect(win.streak?.advanced, isTrue);
      expect(p.overcharge.streak, n);
      expect(p.overcharge.stage, n);
    }
    expect(p.overcharge.best, 5);
  });

  test('winning beyond five starts a new cycle; the count keeps going', () {
    final p = winRun(7);
    expect(p.overcharge.streak, 7);
    expect(p.overcharge.stage, 2);
  });

  test('historical replays are neutral (no farming, no penalty)', () {
    final p = winRun(3);
    final (replayed, win) = winLevel(p, 1);
    expect(win.streak?.advanced, isFalse);
    expect(replayed.overcharge, p.overcharge);
  });

  test('a completed loss resets the streak and keeps the best', () {
    final p = loseLevel(winRun(4), 5);
    expect(p.overcharge.streak, 0);
    expect(p.overcharge.best, 4);
  });

  test('a restart before any move changes nothing', () {
    var p = winRun(2);
    p = updated(p.startLevel(campaign, 3, off, nowMs: 0));
    final left = accepted(p.active!.leave());
    expect(left.phase, isA<Abandoned>());
    p = updated(p.updateSession(left));
    p = updated(p.settle(campaign, off, nowMs: 1, day: day));
    expect(p.overcharge.streak, 2);
  });

  test('boosters, undo and bought moves are legitimate: the win counts', () {
    var p = winRun(2);
    p = updated(p.startLevel(campaign, 3, off, nowMs: 0));
    p = updated(p.updateSession(waste(p.active!, 1)));
    p = updated(p.undoMove(campaign, off, nowMs: 0));
    p = updated(p.updateSession(playWitness(p.active!, campaign.byNumber(3)!)));
    p = updated(p.settle(campaign, off, nowMs: 1, day: day));
    expect(p.overcharge.streak, 3);
  });

  test('closing the app keeps the streak: it is saved with the win', () {
    final p = winRun(3);
    final reloaded = SaveCodec.decode(SaveCodec.encode(p), campaign).state;
    expect(reloaded.overcharge, p.overcharge);
  });

  test('a win settles once: the streak cannot be counted twice', () {
    var p = updated(fresh().startLevel(campaign, 1, off, nowMs: 0));
    p = updated(p.updateSession(playWitness(p.active!, campaign.byNumber(1)!)));
    final once = updated(p.settle(campaign, off, nowMs: 1, day: day));
    expect(once.overcharge.streak, 1);
    expect(
      once.settle(campaign, off, nowMs: 2, day: day),
      isA<PlayerRejected>(),
    );
  });

  test('grants are off by default: the visual streak runs, no boosters', () {
    final p = winRun(5);
    expect(p.overcharge.stage, 5);
    expect(p.inventory, fresh().inventory);
  });

  test('when enabled: a Free Turn at three, a Hint at five, once each', () {
    var p = fresh();
    final grants = <BoosterType?>[];
    for (var n = 1; n <= 5; n++) {
      final (next, win) = winLevel(p, n, config: on);
      grants.add(win.streak?.grant);
      p = next;
    }
    expect(grants, [null, null, BoosterType.freeTurn, null, BoosterType.hint]);
    expect(p.inventory.count(BoosterType.freeTurn), 1);
    expect(p.inventory.count(BoosterType.hint), 1);
  });

  test('the daily cap withholds further grants; a new day resumes them', () {
    var p = fresh();
    final granted = <BoosterType?>[];
    final capped = <BoosterType?>[];
    for (var n = 1; n <= 8; n++) {
      final (next, win) = winLevel(p, n, config: on);
      granted.add(win.streak?.grant);
      capped.add(win.streak?.capped);
      p = next;
    }
    // Stage 3 of the second cycle (win 8) is over today's cap of two.
    expect(granted.whereType<BoosterType>(), hasLength(2));
    expect(capped[7], BoosterType.freeTurn);
    // Next day: the streak keeps counting and grants resume.
    final (_, tomorrow) = winLevel(
      p.copyWith(
        overcharge: const OverchargeState(
          streak: 2,
          best: 8,
          grantDay: day,
          grantsToday: 2,
        ),
      ),
      9,
      config: on,
      today: day + 1,
    );
    expect(tomorrow.streak?.grant, BoosterType.freeTurn);
  });

  test('a new day keeps the streak and resets only the grant count', () {
    const s = OverchargeState(
      streak: 2,
      best: 2,
      grantDay: day,
      grantsToday: 2,
    );
    final step = s.after(
      StreakEvent.firstClear,
      config: on.overcharge,
      day: day + 1,
    );
    expect(step.state.streak, 3);
    expect(step.grant, BoosterType.freeTurn);
    expect(step.state.grantsToday, 1);
    expect(step.state.grantDay, day + 1);
  });

  test('private-reset replays count as first clears but never pay twice', () {
    final run = winRun(3);
    final reset = CampaignReset.apply(run);
    expect(reset.overcharge, run.overcharge, reason: 'reset keeps the streak');
    final (after, win) = winLevel(reset, 1);
    expect(win.coins, 0, reason: 'already paid before the reset');
    expect(after.wallet.balance, reset.wallet.balance);
    expect(after.overcharge.streak, 4);
  });
}
