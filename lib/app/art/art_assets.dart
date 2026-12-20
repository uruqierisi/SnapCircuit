import 'package:flutter/widgets.dart';
import 'package:snap_circuit/app/art/graded_image.dart';
import 'package:snap_circuit/app/theme/art_tones.dart';
import 'package:snap_circuit/game/progression/device_roster.dart';

/// The Phase 18 illustrated assets (D-074): AI-assisted raster art made
/// in Figma under the owner's approval, cut out and compressed by
/// `tool/art/`. Provenance per file: `tool/art/phase18_manifest.json`.
/// Interactive and precise art (tiles, ports, energy, UI) stays in code.
abstract final class ArtAssets {
  static const String _root = 'assets/art';

  static const String skyDay = '$_root/home/sky_day.webp';
  static const String skyNight = '$_root/home/sky_night.webp';
  static const String island = '$_root/home/island.webp';

  /// An island building (`solar`, `turbine`, `lab`, `dish`, `fusion`,
  /// `spire`).
  static String prop(String name) => '$_root/home/prop_$name.webp';

  /// The wind turbine split for animation (Phase 18.11,
  /// `tool/art/split_turbine.py`): the tower without blades, and the rotor.
  static const String propTower = '$_root/home/prop_turbine_tower.webp';
  static const String propRotor = '$_root/home/prop_turbine_rotor.webp';

  /// A mascot pose (`idle`, `cheer`, `worried`, `point`).
  static String mascot(MascotPose pose) => '$_root/mascot/${pose.name}.webp';

  /// Collection artwork of [model].
  static String device(DeviceModel model) =>
      '$_root/devices/${model.name}.webp';

  /// The floating island of 0-based campaign [world] (0…19).
  static String world(int world) =>
      '$_root/worlds/world_${(world + 1).toString().padLeft(2, '0')}.webp';

  static const String worldLocked = '$_root/worlds/world_locked.webp';
  static const String worldGate = '$_root/worlds/world_gate.webp';
  static const String beacon = '$_root/worlds/beacon.webp';
  static const String signpost = '$_root/worlds/signpost.webp';

  /// A reward or store illustration, by file name without extension.
  static String reward(String name) => '$_root/rewards/$name.webp';

  /// The Power Spin machine (Phase 18B): the rotor (eight empty segment
  /// faces, front view, turned in code), its reactor cap, the pointer
  /// clamp and the pedestal.
  static const String spinRotor = '$_root/spin/rotor.webp';
  static const String spinReactor = '$_root/spin/reactor.webp';
  static const String spinPointer = '$_root/spin/pointer.webp';
  static const String spinPedestal = '$_root/spin/pedestal.webp';

  /// A crate layer (Phase 18B, `tool/art/crate_layers.py`): `base` (open,
  /// lid off) or `lid`, of `spark`, `charge` or `surge`, at one shared
  /// pixel scale so the lid seats on the base in code.
  static String crateLayer(String tier, String part) =>
      '$_root/rewards/crate_${tier}_$part.webp';

  /// A full-bleed reward scene backdrop (Phase 18C): `spin_chamber`,
  /// `crate_bay`, `discovery_lab`, `store_workshop`. Layout fractions of
  /// their fixtures live in `SceneFixtures`.
  static String scene(String name) => '$_root/scenes/$name.webp';

  /// A store product illustration (Phase 18C): `coin_canister`,
  /// `coin_chest`, `coin_reactor`, `booster_toolkit`, `delivery_machine`,
  /// `surge_bundle`.
  static String store(String name) => '$_root/store/$name.webp';

  /// A badge or medal frame (Phase 18C): `badge_discovery`,
  /// `badge_collection`, `medal_bronze`, `medal_silver`, `medal_gold`,
  /// `journey_pylon`.
  static String badge(String name) => '$_root/badges/$name.webp';

  /// An achievement category emblem (Phase 18B), by file name.
  static String achievement(String name) => '$_root/achievements/$name.webp';

  /// The Home layers, decoded ahead of time so the first Home frame
  /// never pops in.
  static Future<void> precacheHome(BuildContext context, {required bool dark}) {
    // Same providers (and decode sizes) as the widgets use, so the
    // decoded images are the ones Home and the panels show.
    final images = <ImageProvider>[
      AssetImage(dark ? skyNight : skyDay),
      islandImage(dark: dark),
      for (final pose in MascotPose.values) mascotImage(pose),
      // Small, and shown the instant a Super Hard level is won.
      superHardCrest,
    ];
    return Future.wait([for (final i in images) precacheImage(i, context)]);
  }

  /// The Home island at full source size, night-graded in Dark mode
  /// (the grade is baked in once; Phase 18D Part 2).
  static ImageProvider islandImage({required bool dark}) => dark
      ? const GradedImage(AssetImage(island), ArtTones.night)
      : const AssetImage(island);

  /// The Super Hard victory crest, decoded small (Phase 18C Part 2).
  static ImageProvider get superHardCrest =>
      ResizeImage(AssetImage(badge('crest_super_hard')), width: 160);

  /// Decoded width of every mascot pose: sharp up to about 150 dp tall on
  /// a 2.6× screen, and one shared cache entry per pose at any size.
  static const int mascotDecode = 384;

  /// The decoded mascot pose, shared by Home and the celebration panels.
  static ImageProvider mascotImage(MascotPose pose) =>
      ResizeImage(AssetImage(mascot(pose)), width: mascotDecode);
}

/// The mascot's illustrated poses. Every pose has a blank visor; the eyes
/// are drawn in code so they can blink, look around and emote.
enum MascotPose { idle, cheer, worried, point }
