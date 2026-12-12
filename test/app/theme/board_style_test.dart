import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/theme/board_style.dart';
import 'package:snap_circuit/app/theme/snap_colors.dart';

/// U-4: circuit lines must read on every tile colour (WCAG 1.4.11, 3:1).
void main() {
  const floor = BoardStyle.minConduitContrast;

  for (final style in [BoardStyle.light, BoardStyle.dark]) {
    final name = style.isDark ? 'dark' : 'light';

    group('BoardStyle.$name conduits', () {
      test('idle band stands out from every tile surface', () {
        for (final surface in style.conduitSurfaces) {
          expect(
            BoardStyle.contrastRatio(style.conduitBand, surface),
            greaterThanOrEqualTo(floor),
            reason: 'band on $surface',
          );
        }
      });

      test('powered band stands out from every surface, per channel', () {
        for (var ch = 0; ch < style.channelColors.length; ch++) {
          for (final surface in style.conduitSurfaces) {
            expect(
              BoardStyle.contrastRatio(style.poweredBand(ch), surface),
              greaterThanOrEqualTo(floor),
              reason: 'channel $ch on $surface',
            );
          }
        }
      });

      test('powered stripe is distinct from its band', () {
        for (var ch = 0; ch < style.channelColors.length; ch++) {
          expect(
            BoardStyle.contrastRatio(
              style.poweredStripe(ch),
              style.poweredBand(ch),
            ),
            greaterThan(1.0),
            reason: 'channel $ch',
          );
        }
      });
    });
  }

  test('light idle core reads inside the ink band', () {
    expect(
      BoardStyle.contrastRatio(
        BoardStyle.light.conduitCore,
        BoardStyle.light.conduitBand,
      ),
      greaterThanOrEqualTo(floor),
    );
  });

  test('light board band matches the app theme idle conduit', () {
    expect(BoardStyle.light.conduitBand, SnapColors.light.conduitIdle);
  });

  test('forBrightness picks the theme style', () {
    expect(BoardStyle.forBrightness(Brightness.dark), same(BoardStyle.dark));
    expect(BoardStyle.forBrightness(Brightness.light), same(BoardStyle.light));
  });

  test('channel wraps instead of throwing', () {
    final n = BoardStyle.dark.channelColors.length;
    expect(BoardStyle.dark.channel(n), BoardStyle.dark.channel(0));
  });
}
