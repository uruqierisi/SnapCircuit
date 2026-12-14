import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/game/levels/difficulty.dart';
import 'package:snap_circuit/game/levels/level_prestige.dart';
import 'package:snap_circuit/shared/signature/sig_circuit_complete.dart';

void main() {
  test('prestige follows only the shipped difficulty class', () {
    expect(
      [for (final d in Difficulty.values) LevelPrestige.of(d)],
      [
        LevelPrestige.normal,
        LevelPrestige.normal,
        LevelPrestige.normal,
        LevelPrestige.normal,
        LevelPrestige.hard,
        LevelPrestige.superHard,
      ],
    );
    expect(LevelPrestige.normal.ribbon, isNull);
    expect(LevelPrestige.superHard.ribbon, 'SUPER HARD LEVEL');
  });

  for (final prestige in LevelPrestige.values) {
    testWidgets('circuit complete plays and fades for ${prestige.name}', (
      tester,
    ) async {
      Future<void> at(double t) => tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SigCircuitComplete(
              palette: SignaturePalette.darkMode,
              t: t,
              prestige: prestige,
              event: 'POWER REACTOR · 18 / 20',
            ),
          ),
        ),
      );
      await at(0.1);
      expect(find.text('CIRCUIT COMPLETE'), findsOneWidget);
      if (prestige.ribbon case final r?) expect(find.text(r), findsOneWidget);
      expect(find.text('POWER REACTOR · 18 / 20'), findsNothing);
      await at(0.6);
      expect(find.text('CIRCUIT COMPLETE'), findsNothing);
      expect(find.text('POWER REACTOR · 18 / 20'), findsOneWidget);
      await at(1);
      expect(find.text('POWER REACTOR · 18 / 20'), findsNothing);
    });
  }
}
