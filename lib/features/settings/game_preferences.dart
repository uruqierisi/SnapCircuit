import 'package:flutter/foundation.dart';

/// The player's comfort preferences (GDD §16).
@immutable
final class GamePreferences {
  const GamePreferences({
    this.music = true,
    this.sound = true,
    this.haptics = true,
    this.reducedMotion = false,
  });

  /// Background music, independent of sound effects (Phase 18.8).
  final bool music;
  final bool sound;
  final bool haptics;

  /// In addition to the operating system setting, which always applies.
  final bool reducedMotion;

  GamePreferences copyWith({
    bool? music,
    bool? sound,
    bool? haptics,
    bool? reducedMotion,
  }) => GamePreferences(
    music: music ?? this.music,
    sound: sound ?? this.sound,
    haptics: haptics ?? this.haptics,
    reducedMotion: reducedMotion ?? this.reducedMotion,
  );

  @override
  bool operator ==(Object other) =>
      other is GamePreferences &&
      other.music == music &&
      other.sound == sound &&
      other.haptics == haptics &&
      other.reducedMotion == reducedMotion;

  @override
  int get hashCode => Object.hash(music, sound, haptics, reducedMotion);
}
