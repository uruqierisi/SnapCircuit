import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/art/art_rasters.dart';
import 'package:snap_circuit/features/menu/island/island_life.dart';
import 'package:snap_circuit/features/menu/sig_home_screen.dart';
import 'package:snap_circuit/features/settings/theme_mode_controller.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/progress_state.dart';
import 'package:snap_circuit/game/save/save_codec.dart';
import 'package:snap_circuit/shared/signature/sig_next_device_line.dart';

import '../../helpers/fake_settings_storage.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/real_fonts.dart';
import '../../helpers/sig_app.dart';
import '../../services/fake_save_store.dart';

/// The full Home screen on a realistic mid-campaign save (Phase 18.11
/// owner review), both themes. With `--dart-define=HOME_OUT=<dir>` it is
/// written as PNGs.
void main() {
  const out = String.fromEnvironment('HOME_OUT');
  setUpAll(loadRealFonts);

  FakeSaveStore at(int level) {
    final fresh = PlayerState.initial(EconomyConfig.standard, nowMs: testNowMs);
    final ids = [for (var n = 1; n < level; n++) 'c${'$n'.padLeft(3, '0')}'];
    return FakeSaveStore()
      ..primary = SaveCodec.encodeText(
        fresh.copyWith(
          progress: ProgressState(
            unlockedLevel: level,
            bestStars: {for (final id in ids) id: 2},
          ),
        ),
      );
  }

  for (final dark in [false, true]) {
    final theme = dark ? 'dark' : 'light';
    testWidgets('Home at level 100 ($theme)', (tester) async {
      await tester.runAsync(loadArtRasters);
      addTearDown(deviceRasters.reset);
      await bootToMenu(
        tester,
        size: const Size(393, 851),
        saves: at(100),
        storage: FakeSettingsStorage({
          ThemeModeController.storageKey: dark ? 'dark' : 'light',
        }),
      );
      for (var i = 0; i < 4; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 200)),
        );
        await pumpFrames(tester, total: const Duration(milliseconds: 600));
      }
      expect(tester.takeException(), isNull);
      expect(find.byType(SigHomeScreen), findsOneWidget);
      expect(find.byType(IslandLife), findsOneWidget);
      expect(find.byType(SigNextDeviceLine), findsWidgets);
      if (out.isEmpty) return;
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find
            .ancestor(
              of: find.byType(SigHomeScreen),
              matching: find.byType(RepaintBoundary),
            )
            .first,
      );
      await tester.runAsync(() async {
        final img = await boundary.toImage(pixelRatio: 2);
        final png = await img.toByteData(format: ui.ImageByteFormat.png);
        img.dispose();
        final file = File('$out/home_level100_$theme.png')
          ..createSync(recursive: true);
        await file.writeAsBytes(png!.buffer.asUint8List());
      });
    });
  }
}
