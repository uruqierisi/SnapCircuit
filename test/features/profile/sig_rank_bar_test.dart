import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/features/profile/sig_profile_hero.dart';
import 'package:snap_circuit/game/progression/device_roster.dart';
import 'package:snap_circuit/game/progression/player_profile.dart';

/// Phase 18B: the owner's evidence showed MASTER ELECTRICIAN, "22 STARS TO
/// GRID ARCHITECT" over an empty bar. 278 stars sit 38 of the 60 stars
/// between the ranks (240 → 300), so the fill must be visible and about
/// 63 % of the track.
void main() {
  for (final p in const [SignaturePalette.light, SignaturePalette.darkMode]) {
    testWidgets(
      'rank bar fills between thresholds (${p.dark ? 'dark' : 'light'})',
      (tester) async {
        const stars = 278;
        final rank = PlayerRank.forStars(stars);
        expect(rank, PlayerRank.masterElectrician);
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SigProfileHero(
                palette: p,
                badge: DeviceModel.lamp,
                rank: rank,
                stars: stars,
                next: rank.next,
                chips: const [('LEVELS', '139/10000')],
              ),
            ),
          ),
        );
        expect(find.text('22 STARS TO GRID ARCHITECT'), findsOneWidget);
        final fill = find.descendant(
          of: find.byKey(const ValueKey('sig-rank-fill')),
          matching: find.byType(DecoratedBox),
        );
        final track = tester.getSize(
          find
              .ancestor(
                of: find.byKey(const ValueKey('sig-rank-fill')),
                matching: find.byType(Container),
              )
              .first,
        );
        final bar = tester.getSize(fill.first);
        expect(bar.height, greaterThanOrEqualTo(6));
        // The track has 2 dp of padding on each side.
        expect(bar.width / (track.width - 4), closeTo(38 / 60, 0.02));
      },
    );
  }
}
