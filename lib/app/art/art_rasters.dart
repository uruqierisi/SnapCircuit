import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/game/boosters/booster_type.dart';
import 'package:snap_circuit/game/levels/campaign_structure.dart';
import 'package:snap_circuit/game/progression/device_roster.dart';

/// Decoded illustrations for canvas painters (Phase 18, D-074): the Flame
/// board and the widgets that paint devices or boosters on a canvas.
/// Each set loads once, in parallel with the launch intro; until then (and
/// in unit tests, which never load them) painters fall back to their
/// code-drawn artwork.
final class RasterSet<K extends Object> {
  RasterSet(this._path, this._keys, {required this.decodeSize});

  final String Function(K key) _path;
  final List<K> _keys;

  /// Decoded edge length in pixels.
  final int decodeSize;

  final Map<K, ui.Image> _images = {};
  Future<void>? _loading;

  /// The illustration of [key], or null when not loaded.
  ui.Image? of(K key) => _images[key];

  bool get isLoaded => _images.length == _keys.length;

  /// The load in progress or done, or null if it never started.
  Future<void>? get loading => _loading;

  /// Decodes every image once; later calls return the same future. A
  /// missing or broken file is skipped (that key keeps its code art).
  Future<void> load([AssetBundle? bundle]) => _loading ??= Future.wait([
    for (final key in _keys) _decode(bundle ?? rootBundle, key),
  ]);

  Future<void> _decode(AssetBundle bundle, K key) async {
    try {
      final data = await bundle.load(_path(key));
      final codec = await ui.instantiateImageCodec(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        targetWidth: decodeSize,
        targetHeight: decodeSize,
      );
      final frame = await codec.getNextFrame();
      codec.dispose();
      _images[key] = frame.image;
    } on FlutterError catch (e) {
      debugPrint('art ${_path(key)} unavailable: ${e.message}');
    } on Exception catch (e) {
      debugPrint('art ${_path(key)} failed to decode: $e');
    }
  }

  /// Test hook: forget loaded images.
  @visibleForTesting
  void reset() {
    for (final image in _images.values) {
      image.dispose();
    }
    _images.clear();
    _loading = null;
  }
}

/// The 31 devices: sharp on the album's large cards, about 6 MB decoded.
final RasterSet<DeviceModel> deviceRasters = RasterSet(
  ArtAssets.device,
  DeviceModel.values,
  decodeSize: 224,
);

/// The five booster tools (store, HUD, rewards, spin wheel).
final RasterSet<BoosterType> boosterRasters = RasterSet(
  (b) => ArtAssets.reward('booster_${b.name}'),
  BoosterType.values,
  decodeSize: 192,
);

/// Energy crate illustrations: one closed crate per tier and the open one.
enum CrateArt { spark, charge, surge, open }

/// The crates (events, Journey, spin wheel, crate opening).
final RasterSet<CrateArt> crateRasters = RasterSet(
  (c) => ArtAssets.reward('crate_${c.name}'),
  CrateArt.values,
  decodeSize: 256,
);

/// The twenty world islands (world celebrations), by 0-based world.
/// Decoded at the art's full 384 px (Phase 18B): a world unlock fills
/// about 240 dp, and a 224 px decode upscaled it about 2.8x on a 2.6x
/// phone, which read as blurry (World 2 report). 20 x 384² RGBA is
/// about 11.8 MB.
final RasterSet<int> worldRasters = RasterSet(
  ArtAssets.world,
  List.generate(CampaignStructure.worlds, (w) => w),
  decodeSize: worldDecode,
);

/// Full width of the world island art (`assets/art/worlds/`).
const int worldDecode = 384;

/// Trophies and medals of the milestone celebrations.
enum TrophyArt { trophy, star }

final RasterSet<TrophyArt> trophyRasters = RasterSet(
  (a) => ArtAssets.reward(a.name),
  TrophyArt.values,
  decodeSize: 256,
);

/// Illustrated icons for store rows and rail buttons.
enum IconArt {
  livesRefill('lives_refill'),
  dailyGift('daily_gift');

  const IconArt(this.file);

  final String file;
}

final RasterSet<IconArt> iconRasters = RasterSet(
  (a) => ArtAssets.reward(a.file),
  IconArt.values,
  decodeSize: 192,
);

/// Paints [image] filling the unit box (−1…1) of a canvas painter, a
/// little larger by [scale]. Returns false, painting nothing, when the
/// image is not loaded, so callers draw their code art instead.
bool paintUnitImage(Canvas canvas, ui.Image? image, {double scale = 1.1}) {
  if (image == null) return false;
  canvas.drawImageRect(
    image,
    Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
    Rect.fromLTRB(-scale, -scale, scale, scale),
    Paint()..filterQuality = FilterQuality.medium,
  );
  return true;
}

/// Completes when every illustration set that has started loading is
/// done; null when nothing is pending (all loaded, or never started, as
/// in unit tests). Screens that paint once and then hold still (reduced
/// motion) use it to repaint with the art.
Future<void>? whenArtLoaded() {
  final sets = <RasterSet<Object>>[
    deviceRasters,
    boosterRasters,
    crateRasters,
    worldRasters,
    trophyRasters,
    iconRasters,
  ];
  final pending = [
    for (final s in sets)
      if (!s.isLoaded) ?s.loading,
  ];
  return pending.isEmpty ? null : Future.wait(pending);
}

/// Loads every canvas illustration set.
Future<void> loadArtRasters() => Future.wait([
  deviceRasters.load(),
  boosterRasters.load(),
  crateRasters.load(),
  worldRasters.load(),
  trophyRasters.load(),
  iconRasters.load(),
]);
