import 'dart:async';

import 'package:flame_audio/flame_audio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/services/audio/music_player.dart';
import 'package:snap_circuit/services/audio/music_scene.dart';

/// Resolves assets to a fixed path without touching the file system.
final class _Cache extends AudioCache {
  _Cache() : super(prefix: 'assets/audio/');

  @override
  Future<String> loadPath(String fileName) async => '/cache/$fileName';
}

/// The platform side of one player: its file, volume and whether it runs.
final class _Native {
  String file = '';
  double volume = 1;
  bool playing = false;
  int resumes = 0;
  double? volumeAtFirstResume;
}

/// The real [LayeredMusic] over a fake audio platform (D-101).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const channel = MethodChannel('xyz.luan/audioplayers');
  const global = MethodChannel('xyz.luan/audioplayers.global');
  late Map<String, _Native> players;

  /// Holds position reads back, to interleave a pause with a resume.
  Completer<void>? positionGate;

  setUp(() async {
    players = {};
    positionGate = null;
    final sinks = <String, MockStreamHandlerEventSink>{};
    messenger
      ..setMockMethodCallHandler(global, (_) async => null)
      ..setMockStreamHandler(
        const EventChannel('xyz.luan/audioplayers.global/events'),
        MockStreamHandler.inline(onListen: (_, _) {}),
      )
      ..setMockMethodCallHandler(channel, (call) async {
        final a = Map<String, Object?>.from(call.arguments as Map);
        final id = a['playerId']! as String;
        final native = players.putIfAbsent(id, _Native.new);
        switch (call.method) {
          case 'create':
            messenger.setMockStreamHandler(
              EventChannel('xyz.luan/audioplayers/events/$id'),
              MockStreamHandler.inline(
                onListen: (_, sink) {
                  sinks[id] = sink;
                },
              ),
            );
          case 'setSourceUrl':
            native.file = a['url']! as String;
            sinks[id]!.success({'event': 'audio.onPrepared', 'value': true});
          case 'setVolume':
            native.volume = a['volume']! as double;
          case 'resume':
            native
              ..playing = true
              ..resumes += 1
              ..volumeAtFirstResume ??= native.volume;
          case 'pause':
            native.playing = false;
          case 'getCurrentPosition':
            await positionGate?.future;
            return 1000;
          case 'seek':
            sinks[id]!.success({'event': 'audio.onSeekComplete'});
        }
        return null;
      });
    // Once per process, outside the fake clock of the first test.
    await AudioPlayer.global.ensureInitialized();
  });

  tearDown(() {
    messenger
      ..setMockMethodCallHandler(channel, null)
      ..setMockMethodCallHandler(global, null);
  });

  _Native of(MusicLayer layer) =>
      players.values.singleWhere((n) => n.file.endsWith(layer.platformFile));

  /// Advances the fake clock. The plugin's one-time setup completes in the
  /// real zone, so real events get a turn between ticks.
  Future<void> wait(WidgetTester tester, int ms) async {
    for (var t = 0; t < ms; t += 10) {
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump(const Duration(milliseconds: 10));
    }
  }

  void expectSettled(MusicScene scene) {
    for (final layer in MusicLayer.values) {
      expect(
        of(layer).volume,
        closeTo(LayeredMusic.volume * scene.gainOf(layer), 1e-9),
        reason: '$layer',
      );
    }
  }

  testWidgets('the first play fades in from silence to the usual level', (
    tester,
  ) async {
    final music = LayeredMusic(cache: _Cache());
    unawaited(music.play());
    await wait(tester, 100);
    expect(players, hasLength(MusicLayer.values.length));
    expect(players.values.every((n) => n.playing), isTrue);
    expect(players.values.map((n) => n.volumeAtFirstResume), everyElement(0));

    final heard = <double>[];
    for (var i = 0; i < 24; i++) {
      heard.add(of(MusicLayer.base).volume);
      await wait(tester, 50);
    }
    expect(heard.first, lessThan(LayeredMusic.volume / 2));
    for (var i = 1; i < heard.length; i++) {
      expect(heard[i], greaterThanOrEqualTo(heard[i - 1]));
      expect(heard[i] - heard[i - 1], lessThan(LayeredMusic.volume / 5));
    }
    expectSettled(MusicScene.menu);
    await music.pause();
  });

  testWidgets('leaving Home mid-fade settles on the level mix', (tester) async {
    final music = LayeredMusic(cache: _Cache());
    unawaited(music.play());
    await wait(tester, 400);
    expect(of(MusicLayer.base).volume, lessThan(LayeredMusic.volume));
    music.setScene(MusicScene.play);
    await wait(tester, 1500);
    expectSettled(MusicScene.play);
    expect(players, hasLength(MusicLayer.values.length));
    expect(players.values.map((n) => n.resumes), everyElement(1));
    await music.pause();
  });

  testWidgets('Music off mid-fade stops it; on again finishes the fade', (
    tester,
  ) async {
    final music = LayeredMusic(cache: _Cache());
    unawaited(music.play());
    await wait(tester, 400);
    unawaited(music.pause());
    await wait(tester, 50);
    final held = of(MusicLayer.base).volume;
    expect(players.values.any((n) => n.playing), isFalse);
    await wait(tester, 1500);
    expect(of(MusicLayer.base).volume, held, reason: 'no ramp while off');

    unawaited(music.play());
    await wait(tester, 1500);
    expect(players.values.every((n) => n.playing), isTrue);
    expect(players, hasLength(MusicLayer.values.length));
    expectSettled(MusicScene.menu);
    await music.pause();
  });

  testWidgets('Music off while it is still resuming stays off', (tester) async {
    final music = LayeredMusic(cache: _Cache());
    unawaited(music.play());
    await wait(tester, 400);
    unawaited(music.pause());
    await wait(tester, 50);
    final gate = positionGate = Completer<void>();
    unawaited(music.play());
    await wait(tester, 50);
    unawaited(music.pause());
    await wait(tester, 50);
    gate.complete();
    await wait(tester, 1500);
    expect(players, hasLength(MusicLayer.values.length));
    expect(players.values.map((n) => n.resumes), everyElement(1));
    expect(players.values.any((n) => n.playing), isFalse);
  });

  testWidgets('Music off during the first load never starts it', (
    tester,
  ) async {
    final music = LayeredMusic(cache: _Cache());
    unawaited(music.play());
    unawaited(music.pause());
    await wait(tester, 1500);
    expect(players, hasLength(MusicLayer.values.length));
    expect(players.values.map((n) => n.file), everyElement(isNotEmpty));
    expect(players.values.map((n) => n.resumes), everyElement(0));
  });
}
