import 'package:flutter/widgets.dart';
import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/game/events/energy_crate.dart';

/// Geometry of a layered crate (Phase 18B): the base and the lid are
/// separate images at one scale, so the lid can lift off a base that
/// never warps. Fractions of the base width, as measured by
/// `tool/art/crate_layers.py` (see ASSET_INVENTORY, D-079).
final class CrateLayers {
  const CrateLayers._({
    required this.tier,
    required this.baseAspect,
    required this.lidWidth,
    required this.lidAspect,
    required this.rim,
    required this.seat,
  });

  final CrateTier tier;

  /// Base height / base width.
  final double baseAspect;

  /// Lid width / base width, and lid height / lid width.
  final double lidWidth;
  final double lidAspect;

  /// The base's back rim, and how far below it the closed lid's bottom
  /// edge sits (the front rim), from the base's top.
  final double rim;
  final double seat;

  static CrateLayers of(CrateTier tier) => switch (tier) {
    CrateTier.spark => const CrateLayers._(
      tier: CrateTier.spark,
      baseAspect: 1.1504,
      lidWidth: 0.9316,
      lidAspect: 0.7149,
      rim: 0.2617,
      seat: 0.35,
    ),
    CrateTier.charge => const CrateLayers._(
      tier: CrateTier.charge,
      baseAspect: 1.0918,
      lidWidth: 0.9473,
      lidAspect: 0.7402,
      rim: 0.2891,
      seat: 0.39,
    ),
    CrateTier.surge => const CrateLayers._(
      tier: CrateTier.surge,
      baseAspect: 1.0977,
      lidWidth: 0.9414,
      lidAspect: 0.7635,
      rim: 0.25,
      seat: 0.4,
    ),
  };

  /// Decoded width: sharp at about 240 dp on a 2.6× screen.
  static const int decode = 512;

  ImageProvider get base => ResizeImage(
    AssetImage(ArtAssets.crateLayer(tier.name, 'base')),
    width: decode,
  );

  ImageProvider get lid => ResizeImage(
    AssetImage(ArtAssets.crateLayer(tier.name, 'lid')),
    width: decode,
  );

  /// Lid height as a fraction of the base width.
  double get lidHeight => lidWidth * lidAspect;

  /// Top of the closed lid below the base's top (negative: above it).
  double get lidTop => rim + seat - lidHeight;

  /// The crate's mouth (centre of the open top), below the base's top.
  double get mouth => rim + seat * 0.5;

  /// The closed crate's full height: the lid may rise above the base.
  double get closedHeight => baseAspect - (lidTop < 0 ? lidTop : 0);
}
