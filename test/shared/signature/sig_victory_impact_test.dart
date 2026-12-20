import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/theme/victory_tones.dart';
import 'package:snap_circuit/game/levels/level_prestige.dart';
import 'package:snap_circuit/shared/signature/sig_victory.dart';
import 'package:snap_circuit/shared/signature/sig_victory_impact.dart';

SigVictoryImpact _painter({
  LevelPrestige prestige = LevelPrestige.normal,
  List<double> impacts = const [0, 0, 0],
  double surge = 0,
  double time = 0,
}) => SigVictoryImpact(
  tone: VictoryTones.normal,
  prestige: prestige,
  impacts: impacts,
  surge: surge,
  time: time,
);

void main() {
  group('SigVictoryTimeline.impact', () {
    test('is silent before a star lands and after its impact', () {
      for (var i = 0; i < 3; i++) {
        final lands = SigVictoryTimeline.starLands(i);
        expect(SigVictoryTimeline.impact(lands - 0.01, i), 0);
        expect(
          SigVictoryTimeline.impact(
            lands + SigVictoryTimeline.impactLength + 0.01,
            i,
          ),
          0,
        );
      }
    });

    test('runs 0…1 across the impact window, in star order', () {
      const mid = SigVictoryTimeline.impactLength / 2;
      for (var i = 0; i < 3; i++) {
        final k = SigVictoryTimeline.impact(
          SigVictoryTimeline.starLands(i) + mid,
          i,
        );
        expect(k, closeTo(0.5, 0.01));
      }
      expect(
        SigVictoryTimeline.starLands(1),
        greaterThan(SigVictoryTimeline.starLands(0)),
      );
    });

    test('a star lands inside its own fly-in', () {
      for (var i = 0; i < 3; i++) {
        final start = SigVictoryTimeline.starStart(i);
        expect(SigVictoryTimeline.starLands(i), greaterThan(start));
        expect(
          SigVictoryTimeline.starLands(i),
          lessThan(start + SigVictoryTimeline.starLength),
        );
      }
    });
  });

  group('SigVictoryTimeline.surge', () {
    test('plays only for Super Hard wins with stars', () {
      for (final t in [0.3, 0.45, 0.5, 0.6]) {
        expect(SigVictoryTimeline.surge(t, 3, LevelPrestige.normal), 0);
        expect(SigVictoryTimeline.surge(t, 3, LevelPrestige.hard), 0);
        expect(SigVictoryTimeline.surge(t, 0, LevelPrestige.superHard), 0);
      }
    });

    test('follows the last earned star and then ends', () {
      for (final stars in [1, 2, 3]) {
        final from = SigVictoryTimeline.starLands(stars - 1) + 0.02;
        double at(double t) =>
            SigVictoryTimeline.surge(t, stars, LevelPrestige.superHard);
        expect(at(from - 0.01), 0, reason: 'not before star $stars');
        expect(
          at(from + SigVictoryTimeline.surgeLength / 2),
          inExclusiveRange(0, 1),
        );
        expect(at(from + SigVictoryTimeline.surgeLength + 0.01), 0);
      }
    });
  });

  group('SigVictoryImpact', () {
    test('harder levels throw more sparks', () {
      expect(
        _painter(prestige: LevelPrestige.hard).sparks,
        greaterThan(_painter(prestige: LevelPrestige.normal).sparks),
      );
      expect(
        _painter(prestige: LevelPrestige.superHard).sparks,
        greaterThan(_painter(prestige: LevelPrestige.hard).sparks),
      );
    });

    test('repaints only when something it draws changes', () {
      final a = _painter(impacts: const [0.5, 0, 0]);
      expect(a.shouldRepaint(_painter(impacts: const [0.5, 0, 0])), isFalse);
      expect(a.shouldRepaint(_painter(impacts: const [0.6, 0, 0])), isTrue);
      expect(
        a.shouldRepaint(_painter(impacts: const [0.5, 0, 0], surge: 0.2)),
        isTrue,
      );
      expect(
        a.shouldRepaint(
          _painter(impacts: const [0.5, 0, 0], prestige: LevelPrestige.hard),
        ),
        isTrue,
      );
    });

    test('the middle star is the larger and higher one', () {
      final c = SigVictoryImpact.centres(const Size(360, 120));
      expect(c[1].dy, lessThan(c[0].dy));
      expect(c[0].dy, c[2].dy);
      expect(c[1].dx, 180);
      expect(
        SigVictoryImpact.radius(1),
        greaterThan(SigVictoryImpact.radius(0)),
      );
    });

    testWidgets('paints impacts and the overcharge without error', (
      tester,
    ) async {
      for (final p in [
        _painter(),
        _painter(impacts: const [0.3, 0.7, 0.99]),
        _painter(
          prestige: LevelPrestige.superHard,
          impacts: const [0, 0, 0.5],
          surge: 0.4,
          time: 1.3,
        ),
      ]) {
        await tester.pumpWidget(
          Center(
            child: SizedBox(
              width: 360,
              height: 140,
              child: CustomPaint(painter: p),
            ),
          ),
        );
        expect(tester.takeException(), isNull);
      }
    });
  });
}
