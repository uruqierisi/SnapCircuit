import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/core/constants/app_constants.dart';
import 'package:snap_circuit/features/gameplay/sig_gameplay_screen.dart';
import 'package:snap_circuit/features/menu/intro/intro_timeline.dart';
import 'package:snap_circuit/features/menu/intro/sig_startup_intro.dart';
import 'package:snap_circuit/features/menu/sig_home_screen.dart';
import 'package:snap_circuit/features/settings/preferences_controller.dart';

import '../../../helpers/fake_settings_storage.dart';
import '../../../helpers/pump_app.dart';
import '../../../helpers/real_fonts.dart';
import '../../../helpers/sig_app.dart';
import '../../../services/fake_save_store.dart';

/// A save store whose first read waits for [gate].
class _SlowSaves extends FakeSaveStore {
  final Completer<void> gate = Completer<void>();

  @override
  Future<String?> readPrimary() async {
    await gate.future;
    return super.readPrimary();
  }
}

void main() {
  setUpAll(loadRealFonts);

  group('IntroTimeline', () {
    test('the studio title shows first and is gone before the reveal', () {
      expect(IntroTimeline.studio(0), 0);
      expect(IntroTimeline.studio(0.25), 1);
      expect(IntroTimeline.studio(IntroTimeline.studioGone), 0);
      expect(IntroTimeline.studioGone, lessThan(IntroTimeline.reveal));
    });

    test('the website shows only during the studio beat', () {
      expect(IntroTimeline.website(0.2), 1);
      expect(IntroTimeline.website(0.5), 0);
      expect(IntroTimeline.website(1), 0);
    });

    test('the logo appears at the reveal and rests at full size', () {
      expect(IntroTimeline.logo(IntroTimeline.reveal), 0);
      expect(IntroTimeline.logo(1), 1);
      expect(IntroTimeline.logoScale(1), closeTo(1, 1e-9));
      for (var t = 0.0; t <= 1; t += 0.01) {
        expect(IntroTimeline.logoScale(t), inInclusiveRange(0.89, 1.03));
      }
    });

    test('the flash fires once, at the reveal', () {
      expect(IntroTimeline.flash(IntroTimeline.reveal - 0.01), isNull);
      expect(IntroTimeline.flash(IntroTimeline.reveal + 0.05), isNotNull);
      expect(IntroTimeline.flash(1), isNull);
    });
  });

  group('IntroLayout', () {
    for (final size in const [
      Size(360, 640),
      Size(412, 915),
      Size(800, 1280),
    ]) {
      test('fits a ${size.width.toInt()} × ${size.height.toInt()} screen', () {
        final l = IntroLayout(size);
        final screen = Offset.zero & size;
        expect(screen.contains(l.logo.topLeft), isTrue);
        expect(screen.contains(l.logo.bottomRight), isTrue);
        expect(l.symbol.contains(l.terminalA), isTrue);
        expect(l.symbol.contains(l.terminalB), isTrue);
        final feeds = l.traces.where((t) => t.feedsLogo).toList();
        expect(feeds.map((t) => t.points.last), [l.terminalA, l.terminalB]);
        for (final f in feeds) {
          expect(f.end, closeTo(IntroTimeline.reveal, 1e-9));
        }
        for (final t in l.traces) {
          expect(t.end, lessThanOrEqualTo(1));
        }
      });
    }
  });

  testWidgets('every frame of the intro paints without error', (tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 915));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final time = ValueNotifier<double>(0);
    addTearDown(time.dispose);
    await tester.pumpWidget(MaterialApp(home: SigStartupIntro(time: time)));
    for (var i = 0; i <= 50; i++) {
      time.value = i / 50;
      await tester.pump();
      expect(tester.takeException(), isNull, reason: 'frame $i');
    }
    expect(SigStartupIntro.palette, SignaturePalette.darkMode);
    expect(find.text(AppConstants.attribution), findsNothing);
  });

  group('cold start', () {
    testWidgets('reaches Home in one intro plus the fade', (tester) async {
      await pumpSnapCircuitApp(tester, storage: FakeSettingsStorage());
      await pumpFrames(tester, total: SigMotion.intro + SigMotion.introExit);
      expect(find.byType(SigHomeScreen), findsOneWidget);
      expect(find.byType(SigStartupIntro), findsNothing);
    });

    testWidgets('waits for a slow save, then leaves at once', (tester) async {
      final saves = _SlowSaves();
      await pumpSnapCircuitApp(
        tester,
        storage: FakeSettingsStorage(),
        saves: saves,
      );
      await pumpFrames(tester, total: SigMotion.intro * 2);
      expect(find.byType(SigHomeScreen), findsNothing);
      expect(find.byType(SigStartupIntro), findsOneWidget);

      saves.gate.complete();
      await pumpFrames(tester, total: SigMotion.introExit * 2);
      expect(find.byType(SigHomeScreen), findsOneWidget);
    });

    testWidgets('reduced motion shows two still frames, then Home', (
      tester,
    ) async {
      await pumpSnapCircuitApp(
        tester,
        storage: FakeSettingsStorage({
          PreferencesController.reducedMotionKey: 'true',
        }),
      );
      expect(find.text(AppConstants.developerName), findsOneWidget);
      await pumpFrames(tester, total: SigMotion.introStill);
      expect(find.text(AppConstants.developerName), findsNothing);
      await pumpFrames(tester, total: SigMotion.introStill);
      expect(find.byType(SigHomeScreen), findsOneWidget);
    });

    testWidgets('returning from a level never replays the intro', (
      tester,
    ) async {
      await bootToGame(tester, saves: seededSaves(3));
      expect(find.byType(SigGameplayScreen), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Pause'));
      await pumpFrames(tester);
      await tester.tap(find.text('MENU'));
      await pumpFrames(tester, total: const Duration(seconds: 1));
      expect(find.byType(SigGameplayScreen), findsNothing);
      expect(find.byType(SigStartupIntro), findsNothing);
      expect(find.byType(SigHomeScreen), findsOneWidget);
    });
  });
}
