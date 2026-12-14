import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/game/progression/device_roster.dart';

/// Decoded illustrated device art (Phase 18.3, D-074), shared by the
/// Flame board and every widget that shows a device. Loaded once, in
/// parallel with the launch intro; until then (and in unit tests, which
/// never load it) devices fall back to their code-drawn artwork.
abstract final class DeviceRasters {
  static final Map<DeviceModel, ui.Image> _images = {};
  static Future<void>? _loading;

  /// Decoded edge length in pixels: sharp on the album's large cards,
  /// small enough to keep all thirty-one devices under 5 MB of memory.
  static const int decodeSize = 224;

  /// The illustration of [model], or null when not loaded.
  static ui.Image? of(DeviceModel model) => _images[model];

  static bool get isLoaded => _images.length == DeviceModel.values.length;

  /// Decodes every device once; later calls return the same future.
  /// A missing or broken file is skipped (that device keeps its code art).
  static Future<void> load([AssetBundle? bundle]) =>
      _loading ??= _load(bundle ?? rootBundle);

  static Future<void> _load(AssetBundle bundle) async {
    await Future.wait([
      for (final model in DeviceModel.values) _decode(bundle, model),
    ]);
  }

  static Future<void> _decode(AssetBundle bundle, DeviceModel model) async {
    try {
      final data = await bundle.load(ArtAssets.device(model));
      final codec = await ui.instantiateImageCodec(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        targetWidth: decodeSize,
        targetHeight: decodeSize,
      );
      final frame = await codec.getNextFrame();
      codec.dispose();
      _images[model] = frame.image;
    } on FlutterError catch (e) {
      debugPrint('device art ${model.name} unavailable: ${e.message}');
    } on Exception catch (e) {
      debugPrint('device art ${model.name} failed to decode: $e');
    }
  }

  /// Test hook: forget loaded images.
  @visibleForTesting
  static void reset() {
    for (final image in _images.values) {
      image.dispose();
    }
    _images.clear();
    _loading = null;
  }
}
