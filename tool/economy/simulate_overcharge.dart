import 'dart:io';

import 'package:snap_circuit/game/boosters/booster_type.dart';
import 'package:snap_circuit/game/economy/daily_reward.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/economy/overcharge_config.dart';
import 'package:snap_circuit/game/generation/seeded_random.dart';
import 'package:snap_circuit/game/levels/levels.dart';
import 'package:snap_circuit/game/progression/overcharge_state.dart';

import '../campaign/campaign_v2_spec.dart';
import 'economy_simulator.dart';

/// Phase 18F §11.2: does the OVERCHARGE grant proposal (a Free Turn at the
/// third and a Hint at the fifth consecutive qualifying win, at most
/// [OverchargeConfig.dailyGrantCap] a day) materially change the
/// economy? Plays the Phase 8 archetypes for [days] days with the shipped
/// failure model and the real streak rules, and compares the grants with
/// the boosters and coins the game already gives. Deterministic.
///
/// Usage: `dart run tool/economy/simulate_overcharge.dart [--days N]
/// [--runs N] [--report docs/PHASE18F1_OVERCHARGE_ECONOMY.md]`
void main(List<String> args) {
  var days = 30;
  var runs = 200;
  String? report;
  for (var i = 0; i < args.length; i++) {
    switch (args[i]) {
      case '--days' when i + 1 < args.length:
        days = int.tryParse(args[++i]) ?? days;
      case '--runs' when i + 1 < args.length:
        runs = int.tryParse(args[++i]) ?? runs;
      case '--report' when i + 1 < args.length:
        report = args[++i];
      default:
        stderr.writeln('Unknown argument: ${args[i]}');
        exitCode = 2;
        return;
    }
  }
  final v1 = Campaign.parse(
    File('assets/levels/campaign_v1.json').readAsStringSync(),
  );
  final schedule = [
    for (final l in v1.levels) l.difficulty,
    for (var n = firstV2Level; n <= 3000; n++) profileFor(n).difficulty,
  ];
  // Option A (Phase 18F brief, not released): Free Turn at 3, Hint at 5.
  const proposal = EconomyConfig(
    overcharge: OverchargeConfig(
      grants: {3: BoosterType.freeTurn, 5: BoosterType.hint},
      dailyGrantCap: 2,
    ),
  );
  // Option B, the owner-approved release config (Phase 18F.1 §11).
  const gentle = EconomyConfig.standard;
  List<_Row> table(EconomyConfig config) => [
    for (final a in Archetype.standard)
      _average([
        for (var s = 0; s < runs; s++) _play(a, schedule, config, days, s + 1),
      ], a.name),
    _average([
      for (var s = 0; s < runs; s++)
        _play(
          Archetype.standard[1],
          schedule,
          config,
          days,
          s + 1,
          replayFarmer: true,
        ),
    ], 'Replay farmer (Average skill, replays only)'),
  ];
  final text = [
    _report(
      table(proposal),
      proposal,
      days,
      runs,
      '# OVERCHARGE economy evaluation (Phase 18F, updated 18F.1)\n\n'
      '## A. Option A, not released (Free Turn at 3, Hint at 5, cap 2/day)',
    ),
    _report(
      table(gentle),
      gentle,
      days,
      runs,
      '## B. Option B, released (Hint at 5 only, cap 1/day; '
      '`EconomyConfig.standard`)',
    ),
  ].join('\n');
  stdout.write(text);
  if (report != null) File(report).writeAsStringSync(text);
}

final class _Run {
  int levels = 0;
  int wins = 0;
  int losses = 0;
  int bestStreak = 0;
  int coins = 0;
  int dailyBoosters = 0;
  int journeyBoosters = 0;
  final Map<BoosterType, int> grants = {};
  int capped = 0;

  int get granted => grants.values.fold(0, (a, b) => a + b);
}

/// One player over [days] days: attempts take time, failures reset the
/// streak, first clears grow it, grants follow the shipped rules.
_Run _play(
  Archetype a,
  List<Difficulty> schedule,
  EconomyConfig config,
  int days,
  int seed, {
  bool replayFarmer = false,
}) {
  final rng = SeededRandom(seed);
  double roll() => rng.nextUint32() / 4294967296.0;
  final r = _Run();
  var streak = OverchargeState.empty;
  var level = 0;
  for (var day = 0; day < days; day++) {
    // Daily rewards (7-day cycle): count the boosters it already gives.
    final daily = config.dailyRewards[day % config.dailyRewards.length];
    if (daily is DailyBooster) r.dailyBoosters++;
    if (daily is DailyCoins) r.coins += daily.amount;
    var minutes = 0;
    while (minutes + a.minutesPerAttempt <= a.minutesPerDay) {
      minutes += a.minutesPerAttempt;
      final replay = replayFarmer && level > 0;
      final difficulty = schedule[(replay ? 0 : level) % schedule.length];
      final fail = EconomySimulator.baseFailure(difficulty) * (1.6 - a.skill);
      final rescued = roll() < a.recoverRate * 0.5;
      final lost = roll() < fail && !rescued;
      final StreakStep step;
      if (lost) {
        r.losses++;
        step = streak.after(
          StreakEvent.loss,
          config: config.overcharge,
          day: day,
        );
      } else {
        r.wins++;
        final first = !replay;
        if (first) {
          level++;
          r.levels++;
          r.coins += config.winReward(stars: 3, previousBest: 0);
          if (level % 50 == 0) r.journeyBoosters++;
        }
        step = streak.after(
          first ? StreakEvent.firstClear : StreakEvent.neutral,
          config: config.overcharge,
          day: day,
        );
      }
      streak = step.state;
      if (streak.streak > r.bestStreak) r.bestStreak = streak.streak;
      if (step.grant case final g?) r.grants[g] = (r.grants[g] ?? 0) + 1;
      if (step.capped != null) r.capped++;
      if (replayFarmer && level == 0) level = 1; // one clear, then replays
    }
  }
  return r;
}

final class _Row {
  _Row(this.name);
  final String name;
  double levels = 0;
  double wins = 0;
  double losses = 0;
  double best = 0;
  double coins = 0;
  double daily = 0;
  double journey = 0;
  double freeTurns = 0;
  double hints = 0;
  double capped = 0;
  int maxGrantsInRun = 0;
}

_Row _average(List<_Run> runs, String name) {
  final row = _Row(name);
  final n = runs.length;
  for (final r in runs) {
    row
      ..levels += r.levels / n
      ..wins += r.wins / n
      ..losses += r.losses / n
      ..best += r.bestStreak / n
      ..coins += r.coins / n
      ..daily += r.dailyBoosters / n
      ..journey += r.journeyBoosters / n
      ..freeTurns += (r.grants[BoosterType.freeTurn] ?? 0) / n
      ..hints += (r.grants[BoosterType.hint] ?? 0) / n
      ..capped += r.capped / n;
    if (r.granted > row.maxGrantsInRun) row.maxGrantsInRun = r.granted;
  }
  return row;
}

String _f(double v) => v.toStringAsFixed(1);

String _report(
  List<_Row> rows,
  EconomyConfig config,
  int days,
  int runs,
  String title,
) {
  final price = config.boosterCosts;
  final b = StringBuffer()
    ..writeln(title)
    ..writeln()
    ..writeln(
      'Generated by `dart run tool/economy/simulate_overcharge.dart`. '
      '$runs seeded runs per archetype, $days days each, shipped failure '
      'model (`EconomySimulator.baseFailure`), the Phase 8 archetypes and '
      'the real `OverchargeState` rules with these grants enabled: '
      '${config.overcharge.grants.entries.map((e) => '${e.value.code} at stage ${e.key}').join(', ')}, '
      'cap ${config.overcharge.dailyGrantCap} a day. Coins count level rewards (3 stars) and daily coin rewards '
      'only; Journey boosters are counted, Power Spin and events are not '
      '(conservative: the real game gives more, so grants weigh less).',
    )
    ..writeln()
    ..writeln(
      '| Archetype | Levels | Wins | Losses | Best streak | Coins earned | '
      'Daily boosters | Journey boosters | Free Turns granted | Hints granted '
      '| Grants capped | Grant value (coins) | Grant value / coins |',
    )
    ..writeln('|---|---|---|---|---|---|---|---|---|---|---|---|---|');
  for (final r in rows) {
    final value =
        r.freeTurns * (price[BoosterType.freeTurn] ?? 0) +
        r.hints * (price[BoosterType.hint] ?? 0);
    final share = r.coins == 0 ? 0 : value / r.coins * 100;
    b.writeln(
      '| ${r.name} | ${_f(r.levels)} | ${_f(r.wins)} | ${_f(r.losses)} | '
      '${_f(r.best)} | ${_f(r.coins)} | ${_f(r.daily)} | ${_f(r.journey)} | '
      '${_f(r.freeTurns)} | ${_f(r.hints)} | ${_f(r.capped)} | '
      '${_f(value)} | ${_f(share.toDouble())} % |',
    );
  }
  final cap = config.overcharge.dailyGrantCap * days;
  b
    ..writeln()
    ..writeln(
      'Hard ceiling: ${config.overcharge.dailyGrantCap} grants a day, so at '
      'most $cap boosters in $days days for any player; the most any '
      'simulated run received is '
      '${rows.map((r) => r.maxGrantsInRun).reduce((a, b) => a > b ? a : b)}.',
    )
    ..writeln()
    ..writeln(
      'Farming: replays are neutral, so the replay farmer earns grants only '
      'from first clears (see its row). After a private reset, re-clearing '
      'a level paid before the reset grows the streak but never grants a '
      'booster and pays no coins twice (D-098, Phase 18F.1 G-10).',
    );
  return b.toString();
}
