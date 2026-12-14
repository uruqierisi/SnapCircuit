import 'dart:collection';

/// Why coins moved. Stable names are persisted.
enum CoinReason {
  starting,
  levelReward,
  dailyReward,
  dailyChallenge,
  eventReward,
  rewardedAd,
  boosterPurchase,
  extraMoves,
  livesRefill,
  storePurchase,
  realMoneyPurchase,

  /// Journey Rewards node (Phase 17, D-072).
  journeyReward,

  /// Daily Power Spin (Phase 17, D-072).
  powerSpin,

  /// A cosmetic bought in the Looks shop (Phase 17.9, D-073).
  cosmeticPurchase;

  static CoinReason fromName(String name) {
    for (final reason in values) {
      if (reason.name == name) return reason;
    }
    throw FormatException('Unknown coin reason', name);
  }
}

/// A coin change with a stable id so it applies exactly once (GDD §11).
final class CoinTransaction {
  const CoinTransaction({
    required this.id,
    required this.amount,
    required this.reason,
    required this.atMs,
  });

  /// Unique, deterministic id, e.g. `win:c012:a7` or `buy:hint:a7:c3`.
  final String id;

  /// Positive for credits, negative for spending.
  final int amount;
  final CoinReason reason;

  /// UTC epoch milliseconds.
  final int atMs;
}

/// Outcome of [Wallet.apply].
sealed class WalletOutcome {
  const WalletOutcome();
}

final class WalletApplied extends WalletOutcome {
  const WalletApplied(this.wallet);
  final Wallet wallet;
}

/// The transaction id was applied before; nothing changes.
final class WalletDuplicate extends WalletOutcome {
  const WalletDuplicate();
}

/// Spending more than the balance; nothing changes.
final class WalletInsufficient extends WalletOutcome {
  const WalletInsufficient(this.balance, this.needed);
  final int balance;
  final int needed;
}

/// Coin balance plus the ids of applied transactions (TDD §6).
final class Wallet {
  Wallet({required this.balance, Iterable<String> appliedIds = const []})
    : appliedIds = UnmodifiableListView(List.of(appliedIds)) {
    if (balance < 0) throw ArgumentError.value(balance, 'balance');
  }

  /// Applied ids kept for duplicate detection (oldest dropped first).
  /// Ids embed attempt or date, so old ones can never recur.
  static const int retainedIds = 512;

  final int balance;

  /// Applied transaction ids, oldest first.
  final List<String> appliedIds;

  bool hasApplied(String id) => appliedIds.contains(id);

  WalletOutcome apply(CoinTransaction tx) {
    if (hasApplied(tx.id)) return const WalletDuplicate();
    final next = balance + tx.amount;
    if (next < 0) return WalletInsufficient(balance, -tx.amount);
    final ids = [...appliedIds, tx.id];
    final start = ids.length > retainedIds ? ids.length - retainedIds : 0;
    return WalletApplied(Wallet(balance: next, appliedIds: ids.sublist(start)));
  }

  Map<String, Object?> toJson() => {
    'balance': balance,
    'appliedIds': appliedIds,
  };

  @override
  bool operator ==(Object other) =>
      other is Wallet &&
      other.balance == balance &&
      _listEquals(other.appliedIds, appliedIds);

  @override
  int get hashCode => Object.hash(balance, Object.hashAll(appliedIds));
}

bool _listEquals(List<String> a, List<String> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
