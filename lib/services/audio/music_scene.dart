import 'package:flutter/foundation.dart';

/// The adaptive music layers (Phase 18F §14.2), all 45.7 s loops of the
/// same piece, started together and only ever moved in volume.
enum MusicLayer {
  /// "Lab Loop": the calm bed, always present.
  base('music/lab_loop.ogg'),

  /// A warm lead melody for Home.
  home('music/layer_home.ogg'),

  /// A low drone and shimmer for Hard and Super Hard puzzles.
  tension('music/layer_tension.ogg'),

  /// A restrained heartbeat for the last few moves.
  pulse('music/layer_pulse.ogg');

  const MusicLayer(this.file);

  /// The Ogg Vorbis loop, under `assets/audio/`.
  final String file;

  /// The loop this platform can decode. Apple's player has no Ogg Vorbis
  /// support, so the iOS app bundles AAC copies of the same length (D-100).
  String get platformFile {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) return file;
    return file
        .replaceFirst('music/', 'music_ios/')
        .replaceFirst('.ogg', '.m4a');
  }
}

/// Where the player is, as the music hears it.
final class MusicScene {
  const MusicScene({
    this.home = false,
    this.difficult = false,
    this.lowMoves = false,
    this.ducked = false,
  });

  static const MusicScene menu = MusicScene(home: true);
  static const MusicScene play = MusicScene();

  final bool home;
  final bool difficult;
  final bool lowMoves;

  /// A victory or reward sting plays: the music steps back.
  final bool ducked;

  MusicScene copyWith({bool? difficult, bool? lowMoves, bool? ducked}) =>
      MusicScene(
        home: home,
        difficult: difficult ?? this.difficult,
        lowMoves: lowMoves ?? this.lowMoves,
        ducked: ducked ?? this.ducked,
      );

  /// Relative volume (0…1) of each layer in this scene. The layers of
  /// play never sound at Home, and the base never drops out (only ducks).
  double gainOf(MusicLayer layer) {
    final duck = ducked ? duckGain : 1.0;
    return duck *
        switch (layer) {
          MusicLayer.base => 1.0,
          // Measured: the melody stem is 3.7 LU louder than the bed; 0.55
          // keeps Home about 2 dB above play, warm without a level jump.
          MusicLayer.home => home ? 0.55 : 0,
          MusicLayer.tension => !home && difficult ? 0.75 : 0,
          MusicLayer.pulse => !home && lowMoves ? 0.7 : 0,
        };
  }

  /// How far the music steps back under a sting.
  static const double duckGain = 0.35;

  @override
  bool operator ==(Object other) =>
      other is MusicScene &&
      other.home == home &&
      other.difficult == difficult &&
      other.lowMoves == lowMoves &&
      other.ducked == ducked;

  @override
  int get hashCode => Object.hash(home, difficult, lowMoves, ducked);
}

/// Smooth volume changes: every layer moves toward its target at a fixed
/// rate, so scene changes crossfade over [fade] and never cut.
abstract final class MusicRamp {
  /// Seconds for a full 0 → 1 change.
  static const double fade = 0.9;

  /// One step of [dt] seconds from [current] toward [target].
  static double step(double current, double target, double dt) {
    final delta = dt / fade;
    if ((target - current).abs() <= delta) return target;
    return current + (target > current ? delta : -delta);
  }
}
