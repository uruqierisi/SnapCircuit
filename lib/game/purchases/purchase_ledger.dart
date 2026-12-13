/// Saved purchase bookkeeping (Phase 12, D-066): every delivered
/// transaction id, so a repeated store callback or a restore delivers
/// nothing twice, and the owned non-consumable products.
final class PurchaseLedger {
  PurchaseLedger({
    Iterable<String> transactions = const [],
    Iterable<String> entitlements = const [],
  }) : transactions = Set.unmodifiable(transactions),
       entitlements = Set.unmodifiable(entitlements);

  static final PurchaseLedger empty = PurchaseLedger();

  /// Delivered transaction ids. Real purchases are rare, so all are kept.
  final Set<String> transactions;

  /// Owned non-consumable product ids.
  final Set<String> entitlements;

  bool delivered(String transactionId) => transactions.contains(transactionId);

  bool owns(String productId) => entitlements.contains(productId);

  PurchaseLedger record(String transactionId, {String? entitlement}) =>
      PurchaseLedger(
        transactions: {...transactions, transactionId},
        entitlements: {...entitlements, ?entitlement},
      );

  Map<String, Object?> toJson() => {
    'transactions': transactions.toList()..sort(),
    'entitlements': entitlements.toList()..sort(),
  };

  static PurchaseLedger fromJson(Object? json) {
    if (json is! Map<String, Object?>) {
      throw const FormatException('purchases must be an object');
    }
    Set<String> texts(String key) => switch (json[key]) {
      final List<Object?> list when list.every((v) => v is String) =>
        list.cast<String>().toSet(),
      _ => throw FormatException('purchases.$key must be a list of text'),
    };
    final unknown = json.keys.toSet().difference(const {
      'transactions',
      'entitlements',
    });
    if (unknown.isNotEmpty) {
      throw FormatException('purchases has unknown keys', unknown.join(', '));
    }
    return PurchaseLedger(
      transactions: texts('transactions'),
      entitlements: texts('entitlements'),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is PurchaseLedger &&
      other.transactions.length == transactions.length &&
      other.transactions.containsAll(transactions) &&
      other.entitlements.length == entitlements.length &&
      other.entitlements.containsAll(entitlements);

  @override
  int get hashCode => Object.hash(
    Object.hashAllUnordered(transactions),
    Object.hashAllUnordered(entitlements),
  );
}
