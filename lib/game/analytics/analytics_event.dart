/// One measurement (Phase 13, D-069). Deliberately small: a snake_case
/// name and a few numbers, flags or short identifiers from the game's
/// own vocabulary (level ids, booster names). Never free text, player
/// names, device details, location or any identifier of the player.
final class AnalyticsEvent {
  AnalyticsEvent(this.name, [Map<String, Object> params = const {}])
    : params = Map.unmodifiable(params) {
    if (!_token.hasMatch(name)) throw ArgumentError.value(name, 'name');
    for (final MapEntry(:key, :value) in params.entries) {
      if (!_token.hasMatch(key)) throw ArgumentError.value(key, 'param');
      final ok = switch (value) {
        int() || bool() => true,
        final String s => _token.hasMatch(s),
        _ => false,
      };
      if (!ok) throw ArgumentError.value(value, key, 'not a safe value');
    }
  }

  static final RegExp _token = RegExp(r'^[a-z0-9_\-]{1,40}$');

  final String name;
  final Map<String, Object> params;

  @override
  String toString() => '$name $params';

  @override
  bool operator ==(Object other) =>
      other is AnalyticsEvent &&
      other.name == name &&
      other.params.length == params.length &&
      params.entries.every((e) => other.params[e.key] == e.value);

  @override
  int get hashCode => Object.hash(
    name,
    Object.hashAllUnordered(
      params.entries.map((e) => Object.hash(e.key, e.value)),
    ),
  );
}
