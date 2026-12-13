import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/levels/campaign.dart';

import '../../tool/economy/economy_report.dart';
import '../../tool/economy/economy_simulator.dart';

void main() {
  final campaign = Campaign.parse(
    File('assets/levels/campaign_v1.json').readAsStringSync(),
  );
  final simulator = EconomySimulator(campaign, EconomyConfig.standard);

  test('a seed always gives the same run', () {
    for (final a in Archetype.standard) {
      final x = simulator.run(a, 42);
      final y = simulator.run(a, 42);
      expect(x.coins, y.coins);
      expect(x.spent, y.spent);
      expect(x.checkpoints, y.checkpoints);
    }
  });

  test('coins balance: start + earned − spent, never negative', () {
    for (final a in Archetype.standard) {
      for (var seed = 0; seed < 20; seed++) {
        final r = simulator.run(a, seed);
        expect(
          r.coins,
          EconomyConfig.standard.startingCoins + r.totalEarned - r.totalSpent,
        );
        expect(r.minCoins, greaterThanOrEqualTo(0));
        expect(r.checkpoints, hasLength(10));
      }
    }
  });

  test('a player who never spends only earns', () {
    final r = simulator.run(Archetype.standard.first, 7);
    expect(r.totalSpent, 0);
    expect(r.boostersUsed, 0);
    expect(r.stars, inInclusiveRange(100, 300));
  });

  test('daily rewards and challenges are credited per day', () {
    final daily = EconomySimulator(
      campaign,
      EconomyConfig.standard,
      dailyRewards: const [30, 40],
      dailyChallengeWinRate: 1,
    ).run(Archetype.standard.first, 3);
    expect(daily.earned['daily'], greaterThan(0));
    expect(daily.earned['challenge'], greaterThan(0));
  });

  test('the report lists every archetype and is reproducible', () {
    final a = EconomyReport.render(simulator, Archetype.standard, runs: 5);
    final b = EconomyReport.render(simulator, Archetype.standard, runs: 5);
    expect(a, b);
    for (final x in Archetype.standard) {
      expect(a, contains(x.name));
    }
    expect(a, contains('L100'));
  });
}
