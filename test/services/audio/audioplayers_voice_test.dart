import 'package:flame_audio/flame_audio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/services/audio/sig_voice.dart';

/// Resolves assets to a fixed path without touching the file system.
final class _Cache extends AudioCache {
  _Cache() : super(prefix: 'assets/audio/');

  final List<String> asked = [];

  @override
  Future<String> loadPath(String fileName) async {
    asked.add(fileName);
    return '/cache/$fileName';
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const channel = MethodChannel('xyz.luan/audioplayers');
  const global = MethodChannel('xyz.luan/audioplayers.global');
  late List<String> calls;
  late Map<String, Map<String, Object?>> args;
  final sinks = <String, MockStreamHandlerEventSink>{};
  var failSource = false;

  setUp(() {
    calls = [];
    args = {};
    failSource = false;
    messenger
      ..setMockMethodCallHandler(global, (_) async => null)
      ..setMockMethodCallHandler(channel, (call) async {
        final a = Map<String, Object?>.from(call.arguments as Map);
        final id = a['playerId']! as String;
        calls.add(call.method);
        args[call.method] = a;
        switch (call.method) {
          case 'create':
            messenger.setMockStreamHandler(
              EventChannel('xyz.luan/audioplayers/events/$id'),
              MockStreamHandler.inline(onListen: (_, sink) => sinks[id] = sink),
            );
          case 'setSourceUrl':
            if (failSource) {
              // The Android plugin reports a bad source on the event
              // channel, as well as failing the call.
              sinks[id]!.error(code: 'AndroidAudioError', message: 'bad');
              throw PlatformException(code: 'AndroidAudioError');
            }
            sinks[id]!.success({'event': 'audio.onPrepared', 'value': true});
        }
        return null;
      });
  });

  tearDown(() {
    messenger
      ..setMockMethodCallHandler(channel, null)
      ..setMockMethodCallHandler(global, null);
  });

  test('loading configures everything once, before any play', () async {
    final cache = _Cache();
    final voice = await AudioplayersVoice.load('rotate', cache: cache);
    expect(cache.asked, ['sfx/rotate.wav']);
    expect(
      calls,
      containsAllInOrder([
        'create',
        'setAudioContext',
        'setPlayerMode',
        'setReleaseMode',
        'setVolume',
        'setSourceUrl',
      ]),
    );
    expect(args['setPlayerMode']!['playerMode'], contains('lowLatency'));
    expect(args['setVolume']!['volume'], AudioplayersVoice.volume);
    expect(args['setSourceUrl']!['url'], '/cache/sfx/rotate.wav');
    // Effects never take audio focus (Android focus "none").
    expect(
      args['setAudioContext']!['audioFocus'],
      AndroidAudioFocus.none.value,
      reason: '${args['setAudioContext']}',
    );
    await voice.dispose();
  });

  test('a play is only stop + resume; nothing is re-sent', () async {
    final voice = await AudioplayersVoice.load('snap', cache: _Cache());
    calls.clear();
    await voice.start();
    expect(calls, ['stop', 'resume']);
    calls.clear();
    await voice.stop();
    expect(calls, ['stop']);
    await voice.dispose();
    expect(calls, contains('dispose'));
  });

  test('a source the platform rejects releases the player', () async {
    failSource = true;
    await expectLater(
      AudioplayersVoice.load('coin', cache: _Cache()),
      throwsA(isA<PlatformException>()),
    );
    expect(calls, contains('dispose'));
  });
}
