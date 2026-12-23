import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/boosters/booster_type.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/economy/overcharge_config.dart';
import 'package:snap_circuit/game/levels/campaign.dart';
import 'package:snap_circuit/game/progression/campaign_reset.dart';
import 'package:snap_circuit/game/progression/overcharge_state.dart';
import 'package:snap_circuit/game/progression/player_boosters.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/player_store.dart';
import 'package:snap_circuit/game/save/save_codec.dart';
import 'package:snap_circuit/game/state/session_phase.dart';

import '../../helpers/pump_app.dart';
import 'player_fixtures.dart';

/// Phase 18F §11.3 and Phase 18F.1 §11: every OVERCHARGE streak rule,
/// through the real settlement (exactly once, saved with the win). The
/// release runs Option B ([release]); the disabled and Option A configs
/// stay covered because the rules are data-driven.
void main() {
  final campaign = bundledCampaign();
  const release = EconomyConfig.standard;
  const off = EconomyConfig(overcharge: OverchargeConfig(grantsEnabled: false));
  const optionA = EconomyConfig(
    overcharge: OverchargeConfig(
      grants: {3: BoosterType.freeTurn, 5: BoosterType.hint},
      dailyGrantCap: 2,
    ),
  );
  const day = 20800;

  PlayerState updated(PlayerOutcome o) => switch (o) {
    PlayerUpdated(:final state) => state,
    PlayerRejected(:final reason) => fail('rejected: $reason'),
  };

  (PlayerState, SettledWin) winLevel(
    PlayerState p,
    int n, {
    EconomyConfig config = release,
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

  PlayerState loseLevel(
    PlayerState p,
    int n, {
    EconomyConfig config = release,
  }) {
    var s = updated(p.startLevel(campaign, n, config, nowMs: 0));
    var g = waste(s.active!, 1);
    g = accepted(g.leave()); // left after a move: a failure
    expect(g.phase, isA<Failed>());
    s = updated(s.updateSession(g));
    return updated(s.settle(campaign, config, nowMs: 1, day: day));
  }

  PlayerState fresh() => PlayerState.initial(release, nowMs: 0);

  PlayerState winRun(int count, {EconomyConfig config = release}) {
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

  test('grants disabled: the visual streak runs, no boosters', () {
    final p = winRun(5, config: off);
    expect(p.overcharge.stage, 5);
    expect(p.inventory, fresh().inventory);
  });

  test('Option A config (not released): Free Turn at three, Hint at five', () {
    var p = fresh();
    final grants = <BoosterType?>[];
    for (var n = 1; n <= 5; n++) {
      final (next, win) = winLevel(p, n, config: optionA);
      grants.add(win.streak?.grant);
      p = next;
    }
    expect(grants, [null, null, BoosterType.freeTurn, null, BoosterType.hint]);
    expect(p.inventory.count(BoosterType.freeTurn), 1);
    expect(p.inventory.count(BoosterType.hint), 1);
  });

  test('Option A: the daily cap withholds grants; a new day resumes', () {
    var p = fresh();
    final granted = <BoosterType?>[];
    final capped = <BoosterType?>[];
    for (var n = 1; n <= 8; n++) {
      final (next, win) = winLevel(p, n, config: optionA);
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
      config: optionA,
      today: day + 1,
    );
    expect(tomorrow.streak?.grant, BoosterType.freeTurn);
  });

  test('Option A: a new day keeps the streak, resets the grant count', () {
    const s = OverchargeState(
      streak: 2,
      best: 2,
      grantDay: day,
      grantsToday: 2,
    );
    final step = s.after(
      StreakEvent.firstClear,
      config: optionA.overcharge,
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

  group('Option B (release)', () {
    test('the release config is Option B: one Hint at five, one a day', () {
      const c = OverchargeConfig.standard;
      expect(c.grantsEnabled, isTrue);
      expect(c.grants, {5: BoosterType.hint});
      expect(c.dailyGrantCap, 1);
      expect(c.grantAt(3), isNull, reason: 'no Free Turn at three wins');
    });

    test('first five-win streak: one Hint, saved with the fifth win', () {
      var p = fresh();
      final grants = <BoosterType?>[];
      for (var n = 1; n <= 5; n++) {
        final (next, win) = winLevel(p, n);
        grants.add(win.streak?.grant);
        p = next;
      }
      expect(grants, [null, null, null, null, BoosterType.hint]);
      expect(p.inventory.count(BoosterType.hint), 1);
      expect(p.inventory.count(BoosterType.freeTurn), 0);
      expect((p.overcharge.grantDay, p.overcharge.grantsToday), (day, 1));
      final reloaded = SaveCodec.decode(SaveCodec.encode(p), campaign).state;
      expect(reloaded.inventory.count(BoosterType.hint), 1);
      expect(reloaded.overcharge, p.overcharge);
    });

    test('the granted Hint is an ordinary Hint: it can be used, once', () {
      var p = fresh();
      for (var n = 1; n <= 5; n++) {
        p = winLevel(p, n).$1;
      }
      final used = p.inventory.take(BoosterType.hint);
      expect(used?.count(BoosterType.hint), 0);
      expect(used?.take(BoosterType.hint), isNull, reason: 'only one granted');
    });

    test('a second five-win streak the same day grants nothing more', () {
      var p = fresh();
      final capped = <BoosterType?>[];
      for (var n = 1; n <= 10; n++) {
        final (next, win) = winLevel(p, n);
        capped.add(win.streak?.capped);
        p = next;
      }
      expect(p.overcharge.streak, 10);
      expect(p.overcharge.stage, 5);
      expect(p.inventory.count(BoosterType.hint), 1);
      expect(capped[9], BoosterType.hint, reason: 'withheld, shown honestly');
    });

    test('across midnight: the streak continues, the next day may grant', () {
      var p = winRun(9);
      expect(p.inventory.count(BoosterType.hint), 1);
      final (next, win) = winLevel(p, 10, today: day + 1);
      p = next;
      expect(p.overcharge.streak, 10);
      expect(win.streak?.grant, BoosterType.hint);
      expect(p.inventory.count(BoosterType.hint), 2);
      expect((p.overcharge.grantDay, p.overcharge.grantsToday), (day + 1, 1));
    });

    test('a clock set back to an earlier day grants no extra Hint', () {
      var p = winRun(5);
      expect(p.inventory.count(BoosterType.hint), 1);
      for (var n = 6; n <= 10; n++) {
        p = winLevel(p, n, today: day - 1).$1;
      }
      expect(p.overcharge.stage, 5);
      expect(p.inventory.count(BoosterType.hint), 1);
      expect(p.overcharge.grantDay, day, reason: 'the later day is kept');
    });

    test('a restart between wins changes nothing: no second Hint today', () {
      var p = winRun(5);
      for (var n = 6; n <= 10; n++) {
        p = SaveCodec.decode(SaveCodec.encode(p), campaign).state;
        p = winLevel(p, n).$1;
      }
      expect(p.overcharge.stage, 5);
      expect(p.inventory.count(BoosterType.hint), 1);
    });

    test('historical replays never advance the streak or pay a Hint', () {
      var p = winRun(4);
      for (var i = 0; i < 6; i++) {
        final (next, win) = winLevel(p, 1 + i % 4);
        expect(win.streak?.advanced, isFalse);
        expect(win.streak?.grant, isNull);
        p = next;
      }
      expect(p.overcharge.streak, 4);
      expect(p.inventory.count(BoosterType.hint), 0);
    });

    test('a loss resets the streak; nothing is granted for the loss', () {
      final p = loseLevel(winRun(4), 5);
      expect(p.overcharge.streak, 0);
      expect(p.inventory.count(BoosterType.hint), 0);
    });

    test(
      'private reset: re-clearing paid levels grows the streak, no Hint',
      () {
        final paid = winRun(6, config: off);
        final reset = CampaignReset.apply(paid);
        expect(reset.overcharge.streak, 6);
        var p = reset.copyWith(overcharge: OverchargeState.empty);
        final grants = <BoosterType?>[];
        final capped = <BoosterType?>[];
        for (var n = 1; n <= 5; n++) {
          final (next, win) = winLevel(p, n);
          grants.add(win.streak?.grant);
          capped.add(win.streak?.capped);
          p = next;
        }
        expect(p.overcharge.stage, 5);
        expect(grants.whereType<BoosterType>(), isEmpty);
        expect(capped.whereType<BoosterType>(), isEmpty, reason: 'no promise');
        expect(p.inventory, reset.inventory);
        expect(p.wallet.balance, reset.wallet.balance, reason: 'paid stars');
      },
    );

    test('private reset: a never-paid level as the fifth win grants', () {
      final paid = winRun(4, config: off);
      var p = CampaignReset.apply(paid)
          .copyWith(overcharge: OverchargeState.empty);
      for (var n = 1; n <= 4; n++) {
        p = winLevel(p, n).$1;
      }
      final (after, win) = winLevel(p, 5);
      expect(win.streak?.grant, BoosterType.hint);
      expect(after.inventory.count(BoosterType.hint), 1);
    });

    test('a granted Hint adds to bought Hints; store prices unchanged', () {
      final p = winRun(5);
      final pack = release.storePacks.firstWhere((x) => x.id == 'hint3');
      expect(pack.price, 105);
      final bought = p.buyPack(pack, release, nowMs: 2);
      if (bought case PlayerUpdated(:final state)) {
        expect(state.inventory.count(BoosterType.hint), 4);
        expect(state.wallet.balance, p.wallet.balance - 105);
      } else {
        fail('purchase refused: $bought');
      }
    });
  });
}
