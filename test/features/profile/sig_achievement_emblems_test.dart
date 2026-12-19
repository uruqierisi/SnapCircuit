import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/features/profile/sig_achievements.dart';
import 'package:snap_circuit/game/progression/achievements.dart';

import '../../helpers/real_fonts.dart';
import '../../helpers/render_png.dart';

final GlobalKey _shot = GlobalKey();

/// Phase 18B: every achievement has its own emblem; locked ones show it
/// without colour. Tiers and counts are the save's, never invented.
void main() {
  setUpAll(loadRealFonts);

  List<AchievementStatus> statuses() => [
    for (final (i, a) in Achievements.all.indexed)
      (
        achievement: a,
        value: i.isEven ? a.goals[i % a.goals.length] : 0,
        tier: i.isEven
            ? AchievementTier.values[1 + i % a.goals.length]
            : AchievementTier.none,
        next: null,
      ),
  ];

  test('each achievement has a distinct emblem file', () {
    final names = {
      for (final a in Achievements.all)
        ArtAssets.achievement(switch (a.metric) {
          AchievementMetric.levels => 'circuit_runner',
          AchievementMetric.perfect => 'perfectionist',
          AchievementMetric.stars => 'star_collector',
          AchievementMetric.devices => 'device_collector',
          AchievementMetric.emblems => 'world_powerer',
          AchievementMetric.wins => 'spark_veteran',
          AchievementMetric.spins => 'lucky_spinner',
          AchievementMetric.looks => 'style_maker',
        }),
    };
    expect(names, hasLength(Achievements.all.length));
  });

  for (final p in const [SignaturePalette.light, SignaturePalette.darkMode]) {
    final theme = p.dark ? 'dark' : 'light';
    testWidgets('emblems render, earned in colour, locked in grey ($theme)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360 * 3, 420 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        RepaintBoundary(
          key: _shot,
          child: MaterialApp(
            home: Scaffold(
              backgroundColor: p.backgroundTop,
              body: Padding(
                padding: const EdgeInsets.all(16),
                child: SigAchievements(palette: p, statuses: statuses()),
              ),
            ),
          ),
        ),
      );
      final images = tester
          .widgetList<Image>(find.byType(Image))
          .map((i) => i.image)
          .toList();
      expect(images, hasLength(Achievements.all.length));
      await decodeAll(tester, find.byType(SigAchievements), images);
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.byType(ColorFiltered), findsNWidgets(4), reason: 'locked');
      await capturePng(tester, _shot, '11_profile/achievements_$theme');
    });
  }
}
