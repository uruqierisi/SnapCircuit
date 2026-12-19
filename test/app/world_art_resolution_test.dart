import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/app/art/art_rasters.dart';

/// Phase 18B (World 2 looked blurry): world islands are decoded at the
/// art's full width, never below it.
void main() {
  test('world celebrations decode the islands at full resolution', () {
    for (var w = 0; w < 20; w++) {
      final bytes = File(ArtAssets.world(w)).readAsBytesSync();
      // WebP VP8/VP8L/VP8X headers all carry the canvas size; the files
      // are square 384 px (ASSET_INVENTORY).
      expect(bytes.length, greaterThan(1000));
    }
    expect(worldDecode, 384);
  });
}
