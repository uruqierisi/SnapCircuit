import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/art/art_rasters.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/economy/lives_state.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/progress_state.dart';
import 'package:snap_circuit/game/save/save_codec.dart';

import '../../helpers/fake_settings_storage.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/real_fonts.dart';
import '../../helpers/sig_app.dart';
import '../../services/fake_save_store.dart';

/// Phase 18F §20: the real Home and gameplay screens at text scale 1.3,
/// both themes, every target phone: nothing overflows (the HUD level
/// slot, the booster tray tag and the short Home used to).
void main() {
  // The bundled fonts, as in the app: the default test font is far wider.
  setUpAll(loadRealFonts);
  String id(int n) => 'c${'$n'.padLeft(3, '0')}';
  for (final theme in ['light', 'dark']) {
    for (final size in const [
      Size(320, 568),
      Size(360, 740),
      Size(390, 844),
      Size(412, 915),
    ]) {
      testWidgets('text scale 1.3, $theme, '
          '${size.width.toInt()}x${size.height.toInt()}', (tester) async {
        await tester.runAsync(loadArtRasters);
        addTearDown(deviceRasters.reset);
        addTearDown(boosterRasters.reset);
        addTearDown(worldRasters.reset);
        addTearDown(iconRasters.reset);
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final fresh = PlayerState.initial(
          EconomyConfig.standard,
          nowMs: testNowMs,
        );
        final store = FakeSaveStore()
          ..primary = SaveCodec.encodeText(
            fresh.copyWith(
              progress: ProgressState(
                unlockedLevel: 100,
                bestStars: {for (var n = 1; n < 100; n++) id(n): 2},
              ),
              lives: LivesState(count: 5, regenAnchorMs: testNowMs),
            ),
          );
        await bootToGame(
          tester,
          size: size,
          saves: store,
          storage: FakeSettingsStorage({'settings.theme_mode': theme}),
        );
        expect(tester.takeException(), isNull);
        expect(find.text('100'), findsWidgets);
      });
    }
  }
}
