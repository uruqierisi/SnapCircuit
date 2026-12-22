import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/shared/signature/sig_cinematic_transition.dart';

void main() {
  const sceneKey = Key('scene');

  Future<void> pumpAt(
    WidgetTester tester, {
    required bool fromLight,
    required double value,
  }) async {
    final animation = AlwaysStoppedAnimation<double>(value);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: SigCinematicTransition.build(
          animation: animation,
          fromLight: fromLight,
          child: const SizedBox(key: sceneKey),
        ),
      ),
    );
  }

  double sceneOpacity(WidgetTester tester) => tester
      .widget<FadeTransition>(
        find
            .ancestor(
              of: find.byKey(sceneKey),
              matching: find.byType(FadeTransition),
            )
            .first,
      )
      .opacity
      .value;

  double veilOpacity(WidgetTester tester) => tester
      .widget<FadeTransition>(
        find
            .ancestor(
              of: find.byWidgetPredicate(
                (w) =>
                    w is ColoredBox &&
                    w.color == SignaturePalette.cinematicVeil,
              ),
              matching: find.byType(FadeTransition),
            )
            .first,
      )
      .opacity
      .value;

  group('from Light Mode', () {
    testWidgets('the light screen dims under the veil before the scene '
        'appears', (tester) async {
      await pumpAt(tester, fromLight: true, value: 0.3);
      expect(veilOpacity(tester), greaterThan(0.5));
      expect(sceneOpacity(tester), 0);
    });

    testWidgets('the veil is fully closed before the scene is half in', (
      tester,
    ) async {
      await pumpAt(tester, fromLight: true, value: 0.55);
      expect(veilOpacity(tester), 1);
      expect(sceneOpacity(tester), lessThan(0.5));
    });

    testWidgets('the scene is fully shown at the end', (tester) async {
      await pumpAt(tester, fromLight: true, value: 1);
      expect(veilOpacity(tester), 1);
      expect(sceneOpacity(tester), 1);
    });

    testWidgets('the veil is the dark night tone, never white', (tester) async {
      const veil = SignaturePalette.cinematicVeil;
      expect(veil.computeLuminance(), lessThan(0.02));
      expect(veil.a, 1);
    });
  });

  group('from Dark Mode', () {
    testWidgets('keeps the plain fade, without a veil', (tester) async {
      await pumpAt(tester, fromLight: false, value: 0.3);
      expect(
        find.byWidgetPredicate(
          (w) => w is ColoredBox && w.color == SignaturePalette.cinematicVeil,
        ),
        findsNothing,
      );
      expect(sceneOpacity(tester), closeTo(0.3, 1e-9));
    });
  });

  group('duration', () {
    test('is longer from Light Mode than from Dark Mode', () {
      expect(
        SigCinematicTransition.duration(fromLight: true),
        SigMotion.cinematicIn,
      );
      expect(
        SigCinematicTransition.duration(fromLight: false),
        SigMotion.panelIn,
      );
      expect(SigMotion.cinematicIn, greaterThan(SigMotion.panelIn));
    });

    test('is instant under reduced motion in both themes', () {
      for (final fromLight in [true, false]) {
        expect(
          SigCinematicTransition.duration(fromLight: fromLight, still: true),
          Duration.zero,
        );
      }
    });
  });

  testWidgets('fromLightOf reads the theme brightness', (tester) async {
    late bool light;
    late bool dark;
    await tester.pumpWidget(
      MaterialApp(
        themeAnimationDuration: Duration.zero,
        theme: ThemeData(brightness: Brightness.light),
        home: Builder(
          builder: (c) {
            light = SigCinematicTransition.fromLightOf(c);
            return const SizedBox();
          },
        ),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        themeAnimationDuration: Duration.zero,
        theme: ThemeData(brightness: Brightness.dark),
        home: Builder(
          builder: (c) {
            dark = SigCinematicTransition.fromLightOf(c);
            return const SizedBox();
          },
        ),
      ),
    );
    expect(light, isTrue);
    expect(dark, isFalse);
  });

  group('show', () {
    Future<Future<String?>> open(WidgetTester tester) async {
      late BuildContext opener;
      await tester.pumpWidget(
        MaterialApp(
          themeAnimationDuration: Duration.zero,
          theme: ThemeData(brightness: Brightness.light),
          home: Builder(
            builder: (c) {
              opener = c;
              return const SizedBox();
            },
          ),
        ),
      );
      final result = SigCinematicTransition.show<String>(
        opener,
        builder: (dialog) => TextButton(
          key: sceneKey,
          onPressed: () => Navigator.of(dialog).pop('done'),
          child: const Text('CLOSE SCENE'),
        ),
      );
      await tester.pump();
      return result;
    }

    testWidgets('enters with the dusk veil and returns the result', (
      tester,
    ) async {
      final result = await open(tester);
      await tester.pump(SigMotion.cinematicIn ~/ 2);
      expect(find.byType(ColoredBox), findsWidgets, reason: 'veil');
      await tester.pump(SigMotion.cinematicIn);
      await tester.tap(find.byKey(sceneKey));
      await tester.pump();
      expect(await result, 'done');
    });

    testWidgets('leaves briskly, within the panel duration', (tester) async {
      final result = await open(tester);
      await tester.pump(SigMotion.cinematicIn + SigMotion.cinematicIn);
      await tester.tap(find.byKey(sceneKey));
      await tester.pump();
      await tester.pump(SigMotion.panelIn + const Duration(milliseconds: 20));
      expect(find.byKey(sceneKey), findsNothing);
      expect(await result, 'done');
    });
  });

  group('opaque scenes (Phase 18F.1 §18)', () {
    const below = Key('below');

    Future<void> open(WidgetTester tester, {required bool opaque}) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              key: below,
              onPressed: () => SigCinematicTransition.show<void>(
                context,
                opaque: opaque,
                builder: (_) =>
                    const ColoredBox(key: sceneKey, color: Color(0xFF000000)),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.byKey(below));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
    }

    testWidgets('the screen below shows during the transition, then stops '
        'building once an opaque scene is fully in', (tester) async {
      await open(tester, opaque: true);
      expect(find.byKey(below), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.byKey(sceneKey), findsOneWidget);
      expect(find.byKey(below), findsNothing);
    });

    testWidgets('a translucent scene keeps the screen below', (tester) async {
      await open(tester, opaque: false);
      await tester.pumpAndSettle();
      expect(find.byKey(below), findsOneWidget);
    });
  });
}
