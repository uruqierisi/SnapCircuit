import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/services/audio/music_scene.dart';

void main() {
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  test('iOS plays AAC copies: AVPlayer cannot decode Ogg Vorbis', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    for (final layer in MusicLayer.values) {
      expect(layer.platformFile, startsWith('music_ios/'));
      expect(layer.platformFile, endsWith('.m4a'));
      expect(File('assets/audio/${layer.platformFile}').existsSync(), isTrue);
    }
    expect(
      MusicLayer.values.map((l) => l.platformFile).toSet(),
      hasLength(MusicLayer.values.length),
    );
  });

  test('Android keeps the Ogg Vorbis loops', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    for (final layer in MusicLayer.values) {
      expect(layer.platformFile, layer.file);
      expect(File('assets/audio/${layer.platformFile}').existsSync(), isTrue);
    }
  });
}
