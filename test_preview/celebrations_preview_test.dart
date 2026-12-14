// Dev-only (Phase 18.5): one celebration card of each kind with its
// illustration, at the end of its reveal. See island_preview_test.dart.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/art/art_rasters.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/features/celebrations/sig_celebration_card.dart';
import 'package:snap_circuit/game/milestones/milestone.dart';
import 'package:snap_circuit/game/progression/device_roster.dart';

import '../test/helpers/real_fonts.dart';

void main() {
  setUpAll(loadRealFonts);
  const milestones = <Milestone>[
    DeviceMilestone(device: DeviceModel.teslaCoil, collected: 16, total: 31),
    WorldMilestone(world: 2, worlds: 20),
    LandmarkMilestone(levels: 1000, stars: 2710),
    EventMilestoneReached(eventId: 'reactor', title: 'Power Reactor'),
    CampaignMilestone(levels: 10000, stars: 28000),
  ];
  for (final dark in [false, true]) {
    testWidgets('celebrations dark=$dark', (tester) async {
      await tester.binding.setSurfaceSize(const Size(5 * 330, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.runAsync(loadArtRasters);
      final p = dark ? SignaturePalette.darkMode : SignaturePalette.light;
      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          home: Material(
            color: p.backgroundTop,
            child: Row(
              children: [
                for (final m in milestones)
                  SizedBox(
                    width: 330,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: SigCelebrationCard(
                          palette: p,
                          milestone: m,
                          t: 1,
                          time: 3,
                          onContinue: () {},
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
      await tester.pump();
      await expectLater(
        find.byType(Row).first,
        matchesGoldenFile(
          'goldens/celebrations_${dark ? 'dark' : 'light'}.png',
        ),
      );
    });
  }
}
