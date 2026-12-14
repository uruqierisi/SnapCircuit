import 'package:snap_circuit/game/cosmetics/cosmetic_catalog.dart';

/// Owned and equipped cosmetics (save v10, D-073). An empty slot shows
/// the free default look.
final class CosmeticsState {
  CosmeticsState({
    Set<String> owned = const {},
    Map<CosmeticCategory, String> equipped = const {},
  }) : owned = Set.unmodifiable(owned),
       equipped = Map.unmodifiable(equipped);

  static final CosmeticsState empty = CosmeticsState();

  /// Ids of bought items (never removed).
  final Set<String> owned;

  /// Equipped item id per slot.
  final Map<CosmeticCategory, String> equipped;

  bool owns(String id) => owned.contains(id);

  String? equippedIn(CosmeticCategory category) => equipped[category];

  bool isEquipped(String id) => equipped.values.contains(id);

  CosmeticsState copyWith({
    Set<String>? owned,
    Map<CosmeticCategory, String>? equipped,
  }) => CosmeticsState(
    owned: owned ?? this.owned,
    equipped: equipped ?? this.equipped,
  );

  static const Set<String> keys = {'owned', 'equipped'};

  Map<String, Object?> toJson() => {
    'owned': owned.toList()..sort(),
    'equipped': {for (final c in CosmeticCategory.values) c.name: ?equipped[c]},
  };

  /// Parses and validates: unknown ids, items equipped but not owned, or
  /// an item in the wrong slot are format errors.
  static CosmeticsState fromJson(Map<String, Object?> json) {
    if (json.keys.toSet().difference(keys).isNotEmpty ||
        !keys.every(json.containsKey)) {
      throw FormatException('cosmetics keys must be $keys', json.keys.join());
    }
    final owned = json['owned'];
    final equipped = json['equipped'];
    if (owned is! List<Object?> || owned.any((o) => o is! String)) {
      throw FormatException('cosmetics.owned must be ids', owned);
    }
    if (equipped is! Map<String, Object?>) {
      throw FormatException('cosmetics.equipped must be an object', equipped);
    }
    final ids = owned.cast<String>().toSet();
    for (final id in ids) {
      if (CosmeticCatalog.byId(id) == null) {
        throw FormatException('unknown cosmetic', id);
      }
    }
    final slots = <CosmeticCategory, String>{};
    for (final MapEntry(:key, :value) in equipped.entries) {
      final category = CosmeticCategory.fromName(key);
      final item = value is String ? CosmeticCatalog.byId(value) : null;
      if (item == null || item.category != category || !ids.contains(value)) {
        throw FormatException('cosmetics.equipped.$key is invalid', value);
      }
      slots[category] = item.id;
    }
    return CosmeticsState(owned: ids, equipped: slots);
  }

  @override
  bool operator ==(Object other) =>
      other is CosmeticsState &&
      other.owned.length == owned.length &&
      other.owned.containsAll(owned) &&
      other.equipped.length == equipped.length &&
      equipped.entries.every((e) => other.equipped[e.key] == e.value);

  @override
  int get hashCode => Object.hash(
    Object.hashAllUnordered(owned),
    Object.hashAllUnordered(equipped.entries.map((e) => '${e.key}:${e.value}')),
  );
}
