import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/boosters/booster_type.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/economy/wallet.dart';

void main() {
  CoinTransaction tx(String id, int amount) => CoinTransaction(
    id: id,
    amount: amount,
    reason: CoinReason.levelReward,
    atMs: 0,
  );

  Wallet applied(WalletOutcome outcome) => switch (outcome) {
    WalletApplied(:final wallet) => wallet,
    _ => fail('not applied: $outcome'),
  };

  test('applies credits and debits once per id', () {
    final w = applied(Wallet(balance: 100).apply(tx('win:a1', 40)));
    expect(w.balance, 140);
    expect(w.hasApplied('win:a1'), isTrue);
    expect(w.apply(tx('win:a1', 40)), isA<WalletDuplicate>());
    final spent = applied(w.apply(tx('buy:hint:a1', -40)));
    expect(spent.balance, 100);
  });

  test('never goes negative', () {
    final outcome = Wallet(balance: 10).apply(tx('buy', -11));
    expect(outcome, isA<WalletInsufficient>());
    final insufficient = outcome as WalletInsufficient;
    expect((insufficient.balance, insufficient.needed), (10, 11));
    expect(() => Wallet(balance: -1), throwsArgumentError);
  });

  test('keeps a bounded id history, oldest dropped first', () {
    var w = Wallet(balance: 0);
    for (var i = 0; i < Wallet.retainedIds + 3; i++) {
      w = applied(w.apply(tx('t$i', 1)));
    }
    expect(w.appliedIds, hasLength(Wallet.retainedIds));
    expect(w.hasApplied('t0'), isFalse);
    expect(w.hasApplied('t${Wallet.retainedIds + 2}'), isTrue);
    expect(() => w.appliedIds.add('x'), throwsUnsupportedError);
  });

  test('value equality and json', () {
    final a = Wallet(balance: 5, appliedIds: ['x']);
    expect(a, Wallet(balance: 5, appliedIds: ['x']));
    expect(a, isNot(Wallet(balance: 5, appliedIds: ['y'])));
    expect(a, isNot(Wallet(balance: 5)));
    expect(a.hashCode, Wallet(balance: 5, appliedIds: ['x']).hashCode);
    expect(a.toJson(), {
      'balance': 5,
      'appliedIds': ['x'],
    });
    for (final reason in CoinReason.values) {
      expect(CoinReason.fromName(reason.name), reason);
    }
    expect(() => CoinReason.fromName('gift'), throwsFormatException);
  });

  group('EconomyConfig', () {
    const config = EconomyConfig.standard;

    test('first wins pay by stars, replays only the difference', () {
      expect(config.winReward(stars: 1, previousBest: 0), 20);
      expect(config.winReward(stars: 3, previousBest: 0), 40);
      expect(config.winReward(stars: 3, previousBest: 1), 20);
      expect(config.winReward(stars: 2, previousBest: 2), 0);
      expect(config.winReward(stars: 1, previousBest: 3), 0);
      expect(
        () => config.winReward(stars: 0, previousBest: 0),
        throwsRangeError,
      );
      expect(
        () => config.winReward(stars: 1, previousBest: 4),
        throwsRangeError,
      );
    });

    test('booster prices and unlocks follow the GDD defaults', () {
      expect(config.boosterCost(BoosterType.hammer), 80);
      expect(config.boosterCost(BoosterType.freeTurn), 25);
      expect(config.isBoosterUnlocked(BoosterType.undo, 2), isFalse);
      expect(config.isBoosterUnlocked(BoosterType.undo, 3), isTrue);
      expect(config.isBoosterUnlocked(BoosterType.shuffle, 15), isTrue);
      expect(
        const EconomyConfig(boosterCosts: {}).boosterCost(BoosterType.hint),
        0,
      );
      expect(config.startingCoins, 200);
      expect(config.maxLives, 5);
      expect(config.lifeRegen, const Duration(minutes: 30));
    });
  });
}
