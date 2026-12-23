import 'dart:async';

import 'package:flame_audio/flame_audio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snap_circuit/services/audio/music_scene.dart';

/// The optional background music (Phase 18.8, adaptive since Phase 18F).
/// Independent of sound effects and haptics; the app root starts and
/// pauses it, screens say where the player is with [setScene].
abstract interface class MusicPlayer {
  /// Starts or resumes the music.
  Future<void> play();

  /// Pauses the music where it is.
  Future<void> pause();

  /// Moves the music toward [scene] with a smooth crossfade. Never
  /// restarts it.
  void setScene(MusicScene scene);
}

/// The live music, created at the composition root (`main.dart`). Null in
/// tests and tools: there is then no music.
final musicPlayerProvider = Provider<MusicPlayer?>((ref) => null);

/// The adaptive music: the [MusicLayer] loops (original, synthesised by
/// `tool/audio/generate_music.py` and `generate_music_18f.py`), started
/// together and kept in step, with only their volumes changing as the
/// scene changes. One player per layer, created once (no duplicates, no
/// allocation per level). It mixes with the player's own audio and never
/// requests audio focus (D-057). Loading is lazy; failures are logged and
/// leave the game silent, never blocked.
final class LayeredMusic implements MusicPlayer {
  LayeredMusic({this.cache});

  /// The asset cache (the game's by default; tests pass their own).
  final AudioCache? cache;

  /// Master level, well under the effects (0.8), so it stays background.
  static const double volume = 0.32;

  /// How often volume ramps step.
  static const Duration tick = Duration(milliseconds: 50);

  final Map<MusicLayer, AudioPlayer> _players = {};
  final Map<MusicLayer, double> _gain = {};
  Future<bool>? _loading;
  MusicScene _scene = MusicScene.menu;
  Timer? _ramp;

  /// The latest request: a pause during the first load wins over the
  /// play that started it.
  bool _wanted = false;
  bool _started = false;

  Future<bool> _ready() => _loading ??= _load();

  Future<bool> _load() async {
    try {
      for (final layer in MusicLayer.values) {
        final player = AudioPlayer()
          ..audioCache = cache ?? FlameAudio.audioCache
          ..positionUpdater = null;
        _players[layer] = player;
        await player.setAudioContext(
          AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers)
              .build(),
        );
        await player.setReleaseMode(ReleaseMode.loop);
        // Silent until the first play, whose ramp fades the scene in.
        _gain[layer] = 0;
        await player.setVolume(0);
        await player.setSource(AssetSource(layer.platformFile));
      }
      return true;
    } on Exception catch (e) {
      debugPrint('music unavailable: $e');
      for (final p in _players.values) {
        await p.dispose();
      }
      _players.clear();
      return false;
    }
  }

  @override
  Future<void> play() async {
    _wanted = true;
    if (!await _ready() || !_wanted) return;
    try {
      if (_started) await _resync();
      // Paused meanwhile (Music off, app hidden): stay silent.
      if (!_wanted) return;
      await Future.wait([for (final p in _players.values) p.resume()]);
      _started = true;
      if (_wanted) _startRamp();
    } on Exception catch (e) {
      debugPrint('music could not start: $e');
    }
  }

  /// Puts every layer at the base layer's position, so a resume after
  /// the app was in the background never leaves the layers out of step.
  Future<void> _resync() async {
    final base = _players[MusicLayer.base];
    final at = await base?.getCurrentPosition();
    if (at == null) return;
    await Future.wait([
      for (final MapEntry(:key, :value) in _players.entries)
        if (key != MusicLayer.base) value.seek(at),
    ]);
  }

  @override
  Future<void> pause() async {
    _wanted = false;
    _ramp?.cancel();
    _ramp = null;
    try {
      await Future.wait([for (final p in _players.values) p.pause()]);
    } on Exception catch (e) {
      debugPrint('music could not pause: $e');
    }
  }

  @override
  void setScene(MusicScene scene) {
    if (scene == _scene) return;
    _scene = scene;
    if (_wanted) _startRamp();
  }

  void _startRamp() {
    if (_ramp != null || _players.isEmpty) return;
    _ramp = Timer.periodic(tick, (_) => _step());
  }

  void _step() {
    var moving = false;
    final dt = tick.inMicroseconds / 1e6;
    for (final MapEntry(key: layer, value: player) in _players.entries) {
      final now = _gain[layer] ?? 0;
      final target = _scene.gainOf(layer);
      if (now == target) continue;
      final next = MusicRamp.step(now, target, dt);
      _gain[layer] = next;
      moving = true;
      unawaited(
        player.setVolume(volume * next).catchError((Object e) {
          debugPrint('music volume: $e');
        }),
      );
    }
    if (!moving) {
      _ramp?.cancel();
      _ramp = null;
    }
  }
}
