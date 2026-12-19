import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Where host renders go: `--dart-define=EVIDENCE_OUT=<dir>`; empty skips.
/// These are host-rasteriser design aids, not device evidence.
const String evidenceOut = String.fromEnvironment('EVIDENCE_OUT');

/// Decodes [images] so a following frame paints them.
Future<void> decodeAll(
  WidgetTester tester,
  Finder at,
  Iterable<ImageProvider> images,
) async {
  await tester.runAsync(() async {
    final context = tester.element(at.first);
    for (final image in images) {
      await precacheImage(image, context);
    }
  });
}

/// Writes the repaint boundary [key] to `EVIDENCE_OUT/name.png`.
Future<void> capturePng(WidgetTester tester, GlobalKey key, String name) async {
  if (evidenceOut.isEmpty) return;
  final boundary = key.currentContext?.findRenderObject();
  if (boundary is! RenderRepaintBoundary) return;
  await tester.runAsync(() async {
    final img = await boundary.toImage(pixelRatio: 2);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    img.dispose();
    if (png == null) return;
    final file = File('$evidenceOut/$name.png')..createSync(recursive: true);
    await file.writeAsBytes(png.buffer.asUint8List());
  });
}

/// Writes the screen around [finder] (its outermost repaint boundary) to
/// `EVIDENCE_OUT/name.png`, for whole-app tests without a keyed boundary.
Future<void> captureScreen(
  WidgetTester tester,
  Finder finder,
  String name,
) async {
  if (evidenceOut.isEmpty) return;
  final boundary = tester
      .renderObjectList<RenderObject>(
        find.ancestor(of: finder, matching: find.byType(RepaintBoundary)),
      )
      .whereType<RenderRepaintBoundary>()
      .lastOrNull;
  if (boundary == null) return;
  await tester.runAsync(() async {
    final img = await boundary.toImage(pixelRatio: 2);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    img.dispose();
    if (png == null) return;
    final file = File('$evidenceOut/$name.png')..createSync(recursive: true);
    await file.writeAsBytes(png.buffer.asUint8List());
  });
}
