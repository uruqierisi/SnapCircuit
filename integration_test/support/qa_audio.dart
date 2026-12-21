import 'package:snap_circuit/services/audio/music_player.dart';
import 'package:snap_circuit/services/audio/music_scene.dart';
import 'package:snap_circuit/services/audio/sig_voice.dart';

/// What the real audio path did during an emulator QA scene: every effect
/// the platform player actually started, and every music play or pause.
/// The wrappers forward to the production players, so the sound is real;
/// they only record what happened, with the scene step it happened in.
final class QaAudioLog {
  final List<(String step, String event)> events = [];
  String step = 'start';

  void add(String event) => events.add((step, event));

  /// Events recorded during [step].
  List<String> during(String step) => [
    for (final (s, e) in events)
      if (s == step) e,
  ];

  /// Loads the production SoundPool voice for each effect, logging starts.
  Future<SigVoice> loadVoice(String file) async =>
      _LoggedVoice(file, await AudioplayersVoice.load(file), this);
}

final class _LoggedVoice implements SigVoice {
  _LoggedVoice(this.file, this.inner, this.log);

  final String file;
  final SigVoice inner;
  final QaAudioLog log;

  @override
  Future<void> start() async {
    await inner.start();
    log.add('sfx $file');
  }

  @override
  Future<void> stop() => inner.stop();

  @override
  Future<void> dispose() => inner.dispose();
}

/// The production music loop, logging each play and pause the app asks for.
final class QaLoggedMusic implements MusicPlayer {
  QaLoggedMusic(this.log);

  final QaAudioLog log;
  final LayeredMusic inner = LayeredMusic();

  @override
  Future<void> play() async {
    log.add('music play');
    await inner.play();
  }

  @override
  Future<void> pause() async {
    log.add('music pause');
    await inner.pause();
  }

  @override
  void setScene(MusicScene scene) {
    log.add(
      'music scene home=${scene.home} difficult=${scene.difficult} '
      'low=${scene.lowMoves} ducked=${scene.ducked}',
    );
    inner.setScene(scene);
  }
}
