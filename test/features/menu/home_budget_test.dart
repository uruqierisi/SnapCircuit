import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/art/art_rasters.dart';
import 'package:snap_circuit/features/menu/sig_home_hub.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/progression/overcharge_state.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/progress_state.dart';
import 'package:snap_circuit/game/progression/world_power.dart';
import 'package:snap_circuit/game/save/save_codec.dart';
import 'package:snap_circuit/shared/signature/sig_overcharge_meter.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/sig_app.dart';
import '../../services/fake_save_store.dart';

/// Phase 18F §20: the real Home, with the Living World status and the
/// OVERCHARGE meter, fits every target phone without overflow.
void main() {
  for (final size in const [
    Size(320, 568),
    Size(360, 740),
    Size(390, 844),
    Size(412, 915),
  ]) {
    for (final streak in [0, 3]) {
      testWidgets('Home fits ${size.width.toInt()}×${size.height.toInt()} '
          '(streak $streak)', (tester) async {
        await tester.runAsync(loadArtRasters);
        addTearDown(deviceRasters.reset);
        addTearDown(worldRasters.reset);
        final fresh = PlayerState.initial(
          EconomyConfig.standard,
          nowMs: testNowMs,
        );
        final store = FakeSaveStore()
          ..primary = SaveCodec.encodeText(
            fresh.copyWith(
              progress: ProgressState(
                unlockedLevel: 12,
                bestStars: {
                  for (var n = 1; n < 12; n++) 'c${'$n'.padLeft(3, '0')}': 2,
                },
              ),
              overcharge: OverchargeState(streak: streak, best: streak),
            ),
          );
        await bootToMenu(tester, size: size, saves: store);
        expect(tester.takeException(), isNull);
        expect(find.text(const WorldPower(11).status), findsOneWidget);
        final shown = streak > 0 && size.height >= SigHomeHub.shortHeight;
        expect(
          find.byType(SigOverchargeMeter),
          shown ? findsOneWidget : findsNothing,
        );
      });
    }
  }

  testWidgets('a new player sees no OVERCHARGE meter on Home before '
      'five clears, even with a streak (§15)', (tester) async {
    await tester.runAsync(loadArtRasters);
    addTearDown(deviceRasters.reset);
    addTearDown(worldRasters.reset);
    final fresh = PlayerState.initial(EconomyConfig.standard, nowMs: testNowMs);
    final store = FakeSaveStore()
      ..primary = SaveCodec.encodeText(
        fresh.copyWith(
          progress: ProgressState(
            unlockedLevel: 4,
            bestStars: {for (var n = 1; n < 4; n++) 'c00$n': 3},
          ),
          overcharge: const OverchargeState(streak: 3, best: 3),
        ),
      );
    await bootToMenu(tester, size: const Size(412, 915), saves: store);
    expect(find.byType(SigOverchargeMeter), findsNothing);
  });
}
