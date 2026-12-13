import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:snap_circuit/app/theme/app_theme.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/design_lab/signature/sig_scenes.dart';
import 'package:snap_circuit/design_lab/signature/sig_showcase.dart';
import 'package:snap_circuit/services/content/campaign_loader.dart';

import '../test/helpers/pump_app.dart';

/// Phase 5.4 refined Concept D evidence (`build/evidence/phase5_4/screens/`).
/// Every frame is the design lab on the device: real campaign levels, the
/// real engine, Flame. `--dart-define=ONLY=05,14` limits it to shots whose
/// number starts with one of the given prefixes.
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const only = String.fromEnvironment('ONLY');
  final filter = only.isEmpty ? const <String>[] : only.split(',');
  var converted = false;

  testWidgets('Concept D refined evidence', (tester) async {
    final campaign = await CampaignLoader(rootBundle).load();
    final shots = SigShowcase(SigScenes(campaign)).shots();
    for (final s in shots) {
      if (filter.isNotEmpty && !filter.any(s.name.startsWith)) continue;
      for (final dark in [false, true]) {
        if (!converted) {
          await binding.convertFlutterSurfaceToImage();
          converted = true;
        }
        final p = dark ? SignaturePalette.darkMode : SignaturePalette.light;
        await tester.pumpWidget(
          MaterialApp(
            key: UniqueKey(),
            debugShowCheckedModeBanner: false,
            theme: dark ? AppTheme.dark() : AppTheme.light(),
            home: Scaffold(body: s.build(p)),
          ),
        );
        await pumpFrames(tester, total: s.settle);
        await binding.takeScreenshot(
          'phase5_4/screens/${s.name}_${dark ? 'dark' : 'light'}',
        );
      }
    }
  });
}
