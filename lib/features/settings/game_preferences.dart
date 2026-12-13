import 'package:flutter/foundation.dart';

/// The player's comfort preferences (GDD §16).
@immutable
final class GamePreferences {
  const GamePreferences({
    this.sound = true,
    this.haptics = true,
    this.reducedMotion = false,
  });

  final bool sound;
  final bool haptics;

  /// In addition to the operating system setting, which always applies.
  final bool reducedMotion;

  GamePreferences copyWith({bool? sound, bool? haptics, bool? reducedMotion}) =>
      GamePreferences(
        sound: sound ?? this.sound,
        haptics: haptics ?? this.haptics,
        reducedMotion: reducedMotion ?? this.reducedMotion,
      );

  @override
  bool operator ==(Object other) =>
      other is GamePreferences &&
      other.sound == sound &&
      other.haptics == haptics &&
      other.reducedMotion == reducedMotion;

  @override
  int get hashCode => Object.hash(sound, haptics, reducedMotion);
}
