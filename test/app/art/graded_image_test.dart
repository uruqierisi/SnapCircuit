import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/art/graded_image.dart';
import 'package:snap_circuit/app/theme/art_tones.dart';

/// RGBA bytes of [image] (unpremultiplied).
Future<Uint8List> _pixels(ui.Image image) async {
  final data = await image.toByteData(
    format: ui.ImageByteFormat.rawStraightRgba,
  );
  return data!.buffer.asUint8List();
}

/// A [w]×[h] image filled pixel by pixel from [colours] (row-major).
Future<ui.Image> _image(int w, int h, List<Color> colours) {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  for (var i = 0; i < colours.length; i++) {
    canvas.drawRect(
      Rect.fromLTWH((i % w).toDouble(), (i ~/ w).toDouble(), 1, 1),
      Paint()
        ..color = colours[i]
        ..blendMode = BlendMode.src,
    );
  }
  return recorder.endRecording().toImage(w, h);
}

/// The same pixels drawn through [matrix] by the engine, as a
/// `ColorFiltered` layer would grade them.
Future<ui.Image> _filtered(ui.Image source, List<double> matrix) {
  final recorder = ui.PictureRecorder();
  Canvas(recorder).drawImage(
    source,
    Offset.zero,
    Paint()..colorFilter = ColorFilter.matrix(matrix),
  );
  return recorder.endRecording().toImage(source.width, source.height);
}

void main() {
  const samples = [
    Color(0xFFFFD27A), // lamp
    Color(0xFF39D8FF), // energy
    Color(0xFFE9FEFF), // eye core
    Color(0xFF808080),
    Color(0xFF000000),
    Color(0xFFFFFFFF),
  ];

  testWidgets('ArtTones.grade gives the colour the engine filter gives', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final source = await _image(samples.length, 1, samples);
      final engine = await _pixels(await _filtered(source, ArtTones.night));
      for (var i = 0; i < samples.length; i++) {
        final graded = ArtTones.grade(samples[i], ArtTones.night);
        final mine = [
          graded.r,
          graded.g,
          graded.b,
        ].map((v) => (v * 255).round());
        for (final (c, v) in mine.indexed) {
          expect(
            (engine[i * 4 + c] - v).abs(),
            lessThanOrEqualTo(2),
            reason: 'sample $i channel $c',
          );
        }
      }
    });
  });

  test('ArtTones.grade leaves alpha unchanged for the night grade', () {
    final half = ArtTones.grade(const Color(0x80FFD27A), ArtTones.night);
    expect((half.a * 255).round(), 0x80);
  });

  testWidgets('GradedImage bakes the matrix into the pixels', (tester) async {
    await tester.runAsync(() async {
      final source = await _image(samples.length, 1, samples);
      final png = await source.toByteData(format: ui.ImageByteFormat.png);
      final provider = GradedImage(
        MemoryImage(png!.buffer.asUint8List()),
        ArtTones.night,
      );
      final info = await _first(provider);
      final baked = await _pixels(info.image);
      final engine = await _pixels(await _filtered(source, ArtTones.night));
      expect(info.image.width, samples.length);
      for (var i = 0; i < baked.length; i++) {
        expect((baked[i] - engine[i]).abs(), lessThanOrEqualTo(2));
      }
      info.dispose();
    });
  });

  testWidgets('GradedImage keeps transparent pixels transparent', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final source = await _image(2, 1, const [
        Color(0x00000000),
        Color(0xFF39D8FF),
      ]);
      final png = await source.toByteData(format: ui.ImageByteFormat.png);
      final info = await _first(
        GradedImage(MemoryImage(png!.buffer.asUint8List()), ArtTones.night),
      );
      final baked = await _pixels(info.image);
      expect(baked[3], 0, reason: 'transparent stays transparent');
      expect(baked[7], 255);
      info.dispose();
    });
  });

  test('equal providers share one cache key', () async {
    final bytes = Uint8List.fromList([1, 2, 3]);
    final a = GradedImage(MemoryImage(bytes), ArtTones.night);
    final b = GradedImage(MemoryImage(bytes), List.of(ArtTones.night));
    final c = GradedImage(MemoryImage(bytes), ArtTones.unpowered);
    expect(a, b);
    expect(a.hashCode, b.hashCode);
    expect(a == c, isFalse);
    expect(
      await a.obtainKey(ImageConfiguration.empty),
      await b.obtainKey(ImageConfiguration.empty),
    );
  });
}

Future<ImageInfo> _first(ImageProvider provider) {
  final done = Completer<ImageInfo>();
  final stream = provider.resolve(ImageConfiguration.empty);
  late final ImageStreamListener listener;
  listener = ImageStreamListener((info, _) {
    stream.removeListener(listener);
    done.complete(info);
  }, onError: (Object e, StackTrace? s) => done.completeError(e, s));
  stream.addListener(listener);
  return done.future;
}
