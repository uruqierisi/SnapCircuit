import 'package:snap_circuit/game/progression/journey_state.dart';
import 'package:snap_circuit/game/progression/spin_state.dart';

/// Phase 17 progression rewards in one saved part (save v9, D-072):
/// Journey Rewards, the Daily Power Spin, and which collected devices the
/// player has already looked at in the album (the rest show NEW).
final class RewardsState {
  RewardsState({
    JourneyState? journey,
    this.spin = SpinState.empty,
    Set<String> seenDevices = const {},
  }) : journey = journey ?? JourneyState.empty,
       seenDevices = Set.unmodifiable(seenDevices);

  static final RewardsState empty = RewardsState();

  final JourneyState journey;
  final SpinState spin;

  /// Names of devices opened (or collected before save v9) in the album.
  final Set<String> seenDevices;

  RewardsState copyWith({
    JourneyState? journey,
    SpinState? spin,
    Set<String>? seenDevices,
  }) => RewardsState(
    journey: journey ?? this.journey,
    spin: spin ?? this.spin,
    seenDevices: seenDevices ?? this.seenDevices,
  );

  static const Set<String> keys = {'journey', 'spin', 'seenDevices'};

  Map<String, Object?> toJson() => {
    'journey': journey.toJson(),
    'spin': spin.toJson(),
    'seenDevices': seenDevices.toList()..sort(),
  };

  static RewardsState fromJson(Map<String, Object?> json) {
    if (json.keys.toSet().difference(keys).isNotEmpty ||
        !keys.every(json.containsKey)) {
      throw FormatException('rewards keys must be $keys', json.keys.toString());
    }
    final journey = json['journey'];
    final spin = json['spin'];
    final seen = json['seenDevices'];
    if (journey is! Map<String, Object?>) {
      throw FormatException('rewards.journey must be an object', journey);
    }
    if (spin is! Map<String, Object?>) {
      throw FormatException('rewards.spin must be an object', spin);
    }
    if (seen is! List<Object?> || seen.any((s) => s is! String)) {
      throw FormatException('rewards.seenDevices must be names', seen);
    }
    return RewardsState(
      journey: JourneyState.fromJson(journey),
      spin: SpinState.fromJson(spin),
      seenDevices: seen.cast<String>().toSet(),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is RewardsState &&
      other.journey == journey &&
      other.spin == spin &&
      other.seenDevices.length == seenDevices.length &&
      other.seenDevices.containsAll(seenDevices);

  @override
  int get hashCode =>
      Object.hash(journey, spin, Object.hashAllUnordered(seenDevices));
}
