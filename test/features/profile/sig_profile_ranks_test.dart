import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/features/profile/sig_profile.dart';
import 'package:snap_circuit/game/levels/campaign_structure.dart';
import 'package:snap_circuit/game/progression/player_profile.dart';
import 'package:snap_circuit/game/progression/progress_view.dart';

import '../../helpers/real_fonts.dart';

/// The late ranks of the 10,000-level campaign (Phase 16) fit the
/// profile on a small phone, in both themes.
void main() {
  setUpAll(loadRealFonts);

  ProgressView cleared(int levels, int stars) => ProgressView(
    levels: CampaignStructure.levels,
    unlockedLevel: levels + 1,
    stars: [
      for (var l = 1; l <= CampaignStructure.levels; l++)
        l <= levels ? stars : 0,
    ],
  );

  for (final palette in [SignaturePalette.light, SignaturePalette.darkMode]) {
    for (final (levels, stars, title) in [
      (5000, 3, 'Voltage Master'),
      (9999, 3, 'Circuit Sovereign'),
    ]) {
      testWidgets('$title fits at 360 dp', (tester) async {
        await tester.binding.setSurfaceSize(const Size(360, 740));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(
          MaterialApp(
            home: SigProfile(
              palette: palette,
              progress: cleared(levels, stars),
              profile: PlayerProfile.empty,
              onBadge: (_) {},
            ),
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);
        expect(find.text(title.toUpperCase()), findsOneWidget);
      });
    }
  }
}
