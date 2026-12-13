import 'package:flutter/material.dart';
import 'package:snap_circuit/design_lab/art/glyphs.dart';
import 'package:snap_circuit/design_lab/signature/sig_gallery.dart';
import 'package:snap_circuit/design_lab/signature/sig_progress_preview.dart';
import 'package:snap_circuit/design_lab/signature/sig_scenes.dart';
import 'package:snap_circuit/design_lab/signature/sig_showcase.dart';
import 'package:snap_circuit/features/menu/sig_home_hub.dart';
import 'package:snap_circuit/features/menu/sig_menus.dart';
import 'package:snap_circuit/features/progression/sig_collection.dart';
import 'package:snap_circuit/features/progression/sig_device_detail.dart';
import 'package:snap_circuit/features/progression/sig_map.dart';
import 'package:snap_circuit/features/settings/game_preferences.dart';
import 'package:snap_circuit/features/settings/sig_settings.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/shared/signature/sig_panels.dart';

/// Concept D non-gameplay previews (galleries and other screens).
abstract final class SigShowcaseScreens {
  static List<SigShot> shots(SigScenes sc) => [
    SigShot(
      '18_devices',
      'Device artwork gallery',
      (p) => SigDeviceGallery(palette: p),
    ),
    SigShot(
      '18b_devices_closeup',
      'Device close-ups',
      (p) => SigDeviceCloseups(palette: p),
    ),
    SigShot(
      '19_boosters',
      'Booster artwork gallery',
      (p) => SigBoosterGallery(palette: p),
    ),
    SigShot(
      '20_main_menu',
      'Home Hub',
      (p) => SigHomeHub(
        palette: p,
        data: (
          progress: SigProgressPreview.view,
          lives: SigProgressPreview.lives,
          millisUntilNext: null,
          coins: SigProgressPreview.coins,
          level: SigProgressPreview.view.current,
        ),
        onPlay: () {},
        onSettings: () {},
      ),
    ),
    SigShot(
      '21_level_map',
      'Level map',
      (p) => SigLevelMap(palette: p, progress: SigProgressPreview.view),
    ),
    SigShot(
      '22_settings',
      'Settings',
      (p) => SigSettings(
        palette: p,
        data: (
          prefs: const GamePreferences(),
          theme: p.dark ? ThemeMode.dark : ThemeMode.light,
        ),
        onSound: (_) {},
        onHaptics: (_) {},
        onReducedMotion: (_) {},
        onTheme: (_) {},
        onLicences: () {},
      ),
    ),
    SigShot(
      '23_collection',
      'Device collection',
      (p) => SigCollection(palette: p, progress: SigProgressPreview.view),
    ),
    SigShot(
      '23b_device_detail',
      'Device detail',
      (p) =>
          SigDeviceDetail(palette: p, device: LabDevice.robot, milestone: 20),
    ),
    SigShot(
      '24_splash',
      'Splash',
      (p) => SigSplash(palette: p),
      settle: const Duration(milliseconds: 2000),
    ),
    SigShot(
      '25_pause',
      'Pause',
      (p) => SigPause(
        palette: p,
        behind: SigShowcase.screen(p, sc.partial(36, 0.4)),
        onResume: () {},
        onRestart: () {},
        onMenu: () {},
        costsLife: true,
      ),
    ),
    SigShot(
      '26_out_of_lives',
      'Out of lives',
      (p) => SigOutOfLives(
        palette: p,
        behind: SigShowcase.screen(p, sc.outOfMoves(20), lives: 0),
        lives: 0,
        maxLives: 5,
        millisUntilNext: 2 * 60 * 1000 + 13 * 1000,
        regen: EconomyConfig.standard.lifeRegen,
        onMenu: () {},
      ),
    ),
  ];
}
