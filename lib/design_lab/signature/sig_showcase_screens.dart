import 'package:snap_circuit/design_lab/art/glyphs.dart';
import 'package:snap_circuit/design_lab/signature/sig_collection.dart';
import 'package:snap_circuit/design_lab/signature/sig_device_detail.dart';
import 'package:snap_circuit/design_lab/signature/sig_gallery.dart';
import 'package:snap_circuit/design_lab/signature/sig_map.dart';
import 'package:snap_circuit/design_lab/signature/sig_menus.dart';
import 'package:snap_circuit/design_lab/signature/sig_panels.dart';
import 'package:snap_circuit/design_lab/signature/sig_scenes.dart';
import 'package:snap_circuit/design_lab/signature/sig_showcase.dart';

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
      'Main menu',
      (p) => SigMainMenu(palette: p, hero: sc.solved(5)),
    ),
    SigShot('21_level_map', 'Level map', (p) => SigLevelMap(palette: p)),
    SigShot('22_settings', 'Settings', (p) => SigSettings(palette: p)),
    SigShot(
      '23_collection',
      'Device collection',
      (p) => SigCollection(palette: p),
    ),
    SigShot(
      '23b_device_detail',
      'Device detail',
      (p) => SigDeviceDetail(palette: p, device: LabDevice.robot),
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
      ),
    ),
    SigShot(
      '26_out_of_lives',
      'Out of lives',
      (p) => SigOutOfLives(
        palette: p,
        behind: SigShowcase.screen(p, sc.outOfMoves(20), lives: 0),
      ),
    ),
  ];
}
