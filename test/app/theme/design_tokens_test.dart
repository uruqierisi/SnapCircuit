import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/licenses.dart';
import 'package:snap_circuit/app/theme/app_theme.dart';
import 'package:snap_circuit/app/theme/app_typography.dart';
import 'package:snap_circuit/app/theme/snap_colors.dart';
import 'package:snap_circuit/app/theme/tokens/dimensions.dart';
import 'package:snap_circuit/app/theme/tokens/palette.dart';
import 'package:snap_circuit/core/constants/app_constants.dart';

/// WCAG 2.x contrast ratio.
double contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

const _textAA = 4.5;
const _nonTextAA = 3.0;

void main() {
  group('Palette', () {
    test('brand and V5 values match the approved references exactly', () {
      expect(Palette.electricBlue, const Color(0xFF0066FF));
      expect(Palette.midnightNavy, const Color(0xFF080F1E));
      expect(Palette.gold, const Color(0xFFFFD500));
      expect(Palette.orange, const Color(0xFFFF5700));
      expect(Palette.green, const Color(0xFF20D953));
      expect(Palette.red, const Color(0xFFFF3045));
      expect(Palette.violet, const Color(0xFF873BFF));
      expect(Palette.lightBackground, const Color(0xFFF3F4EF));
      expect(Palette.lightText, const Color(0xFF16242E));
      expect(Palette.darkBackground, const Color(0xFF111923));
      expect(Palette.darkText, const Color(0xFFF7FAF7));
    });

    test('circuit colours are distinct', () {
      expect(Palette.circuitColors.toSet(), hasLength(6));
    });
  });

  for (final (name, c) in [
    ('light', SnapColors.light),
    ('dark', SnapColors.dark),
  ]) {
    group('SnapColors.$name accessibility (WCAG AA)', () {
      test('primary text on background and surfaces', () {
        for (final bg in [c.background, c.surface, c.surfaceRaised]) {
          expect(contrast(c.textPrimary, bg), greaterThanOrEqualTo(_textAA));
        }
      });

      test('muted text on background and surfaces', () {
        for (final bg in [c.background, c.surface, c.surfaceRaised]) {
          expect(contrast(c.textMuted, bg), greaterThanOrEqualTo(_textAA));
        }
      });

      test('link text on background and surface', () {
        expect(contrast(c.link, c.background), greaterThanOrEqualTo(_textAA));
        expect(contrast(c.link, c.surface), greaterThanOrEqualTo(_textAA));
      });

      test('button label on primary', () {
        expect(contrast(c.onPrimary, c.primary), greaterThanOrEqualTo(_textAA));
      });

      test('primary as a UI component against the background', () {
        expect(
          contrast(c.primary, c.background),
          greaterThanOrEqualTo(_nonTextAA),
        );
      });

      test('idle conduits stand out from tiles', () {
        expect(
          contrast(c.conduitIdle, c.tile),
          greaterThanOrEqualTo(_nonTextAA),
          skip: name == 'light'
              ? 'OUTSTANDING REQUIREMENT (PROJECT_STATUS U-4): light tiles '
                    'are coloured per circuit in V5; un-skip once the tile '
                    'art meets 3:1 (DESIGN_SYSTEM §5).'
              : null,
        );
      });
    });
  }

  group('SnapColors', () {
    test('dark is designed, not an inversion of light', () {
      expect(SnapColors.dark.background, isNot(SnapColors.light.background));
      expect(SnapColors.dark.surface, isNot(SnapColors.light.surface));
      expect(SnapColors.dark.dangerSurface, isNot(SnapColors.dark.danger));
    });

    test('copyWith replaces only given roles', () {
      final c = SnapColors.light.copyWith(primary: Palette.violet);
      expect(c.primary, Palette.violet);
      expect(c.background, SnapColors.light.background);
    });

    test('lerp interpolates between themes and tolerates null', () {
      final mid = SnapColors.light.lerp(SnapColors.dark, 0.5);
      expect(mid.background, isNot(SnapColors.light.background));
      expect(SnapColors.light.lerp(null, 0.5), same(SnapColors.light));
      expect(
        SnapColors.light.lerp(SnapColors.dark, 1).background,
        SnapColors.dark.background,
      );
    });
  });

  group('AppTheme', () {
    for (final (name, theme, expected) in [
      ('light', AppTheme.light(), SnapColors.light),
      ('dark', AppTheme.dark(), SnapColors.dark),
    ]) {
      test('$name exposes its SnapColors and token-driven components', () {
        expect(theme.extension<SnapColors>(), expected);
        expect(theme.colorScheme.primary, Palette.electricBlue);
        expect(theme.scaffoldBackgroundColor, expected.background);
        expect(theme.textTheme.bodyMedium?.fontFamily, FontFamilies.body);
        expect(theme.textTheme.displayLarge?.fontFamily, FontFamilies.display);
        final shape = theme.dialogTheme.shape! as RoundedRectangleBorder;
        expect(
          shape.borderRadius,
          const BorderRadius.all(Radius.circular(Radii.panel)),
        );
      });
    }

    testWidgets('context.snapColors resolves from the theme', (tester) async {
      late SnapColors resolved;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          home: Builder(
            builder: (context) {
              resolved = context.snapColors;
              return const SizedBox();
            },
          ),
        ),
      );
      expect(resolved, SnapColors.dark);
    });
  });

  group('Dimension and motion tokens', () {
    test('tile radius stays within the approved 8–12 % range', () {
      expect(Radii.tileFraction, inInclusiveRange(0.08, 0.12));
      expect(Radii.forTile(100), closeTo(10, 1e-9));
    });

    test('board targets 90 % width and touch targets meet 48 dp', () {
      expect(LayoutTokens.boardWidthFraction, 0.90);
      expect(LayoutTokens.minTouchTarget, greaterThanOrEqualTo(48));
    });

    test('reduced motion collapses durations', () {
      expect(
        Motion.resolve(Motion.standard, reduceMotion: true),
        Duration.zero,
      );
      expect(
        Motion.resolve(Motion.standard, reduceMotion: false),
        Motion.standard,
      );
    });
  });

  group('Brand constants', () {
    test('attribution text is exact', () {
      expect(AppConstants.attribution, 'Created by elevateurbox.com');
      expect(AppConstants.developerUrl, 'https://elevateurbox.com');
      expect(AppConstants.developerName, 'ElevateUrBox');
    });
  });

  group('Bundled fonts and licences', () {
    TestWidgetsFlutterBinding.ensureInitialized();

    test('font files are bundled as local assets', () async {
      for (final path in [
        'assets/fonts/space_grotesk/SpaceGrotesk-Regular.ttf',
        'assets/fonts/space_grotesk/SpaceGrotesk-Bold.ttf',
        'assets/fonts/barlow_condensed/BarlowCondensed-Bold.ttf',
      ]) {
        final data = await rootBundle.load(path);
        expect(data.lengthInBytes, greaterThan(50000), reason: path);
      }
    });

    test('OFL licences are registered for both families', () async {
      BundledLicenses.register();
      final entries = await LicenseRegistry.licenses.toList();
      final packages = entries.expand((e) => e.packages).toSet();
      expect(packages, containsAll(['Space Grotesk', 'Barlow Condensed']));
      final ofl = entries.where((e) => e.packages.contains('Space Grotesk'));
      expect(
        ofl.first.paragraphs.map((p) => p.text).join(' '),
        contains('SIL OPEN FONT LICENSE Version 1.1'),
      );
    });
  });
}
