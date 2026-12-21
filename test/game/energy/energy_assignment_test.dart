import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/energy/energy_assignment.dart';
import 'package:snap_circuit/game/energy/energy_kind.dart';

void main() {
  const lastLevel = 10000;

  group('EnergyKind', () {
    test('unlocks follow the owner brief', () {
      expect(EnergyKind.electricBlue.unlockLevel, 1);
      expect(EnergyKind.solarOrange.unlockLevel, 1);
      expect(EnergyKind.plasmaGreen.unlockLevel, 21);
      expect(EnergyKind.quantumPurple.unlockLevel, 51);
      expect(EnergyKind.reactorRed.unlockLevel, 101);
      expect(EnergyKind.cryoCyan.unlockLevel, 201);
      expect(EnergyKind.goldenEnergy.unlockLevel, 351);
      expect(EnergyKind.fusionPink.unlockLevel, 501);
    });

    test('every identity has its own shape and motion', () {
      final shapes = {for (final k in EnergyKind.values) k.symbol};
      final motions = {for (final k in EnergyKind.values) k.motion};
      expect(shapes, hasLength(EnergyKind.values.length));
      expect(motions, hasLength(EnergyKind.values.length));
    });

    test('the first channels keep their pre-18E shapes', () {
      // circle, diamond, square: channels 0, 1, 2 before Phase 18E.
      expect(EnergyKind.electricBlue.symbol, 0);
      expect(EnergyKind.solarOrange.symbol, 1);
      expect(EnergyKind.plasmaGreen.symbol, 2);
    });

    test('confusing is symmetric', () {
      for (final (a, b) in EnergyKind.confusable) {
        expect(EnergyKind.confusing(a, b), isTrue);
        expect(EnergyKind.confusing(b, a), isTrue);
      }
      expect(
        EnergyKind.confusing(EnergyKind.electricBlue, EnergyKind.solarOrange),
        isFalse,
      );
    });
  });

  group('EnergyAssignment.forLevel', () {
    test('is deterministic', () {
      for (final n in [1, 20, 21, 77, 350, 501, 4999, lastLevel]) {
        for (var ch = 1; ch <= 4; ch++) {
          expect(
            EnergyAssignment.forLevel(n, ch),
            EnergyAssignment.forLevel(n, ch),
          );
        }
      }
    });

    test('gives each channel its own identity', () {
      for (var n = 1; n <= lastLevel; n++) {
        for (var ch = 1; ch <= 4; ch++) {
          final kinds = EnergyAssignment.forLevel(n, ch);
          expect(kinds, hasLength(ch), reason: 'level $n');
          expect(kinds.toSet(), hasLength(ch), reason: 'level $n');
        }
      }
    });

    test('only shows identities already introduced', () {
      for (var n = 1; n <= lastLevel; n++) {
        final open = EnergyKind.unlockedAt(n).length;
        for (final k in EnergyAssignment.forLevel(n, open < 3 ? open : 3)) {
          expect(
            k.unlockLevel,
            lessThanOrEqualTo(n),
            reason: 'level $n shows $k',
          );
        }
      }
    });

    test('levels 1-20 use only Blue and Orange', () {
      for (var n = 1; n <= 20; n++) {
        expect(EnergyAssignment.forLevel(n, 2).toSet(), {
          EnergyKind.electricBlue,
          EnergyKind.solarOrange,
        });
      }
    });

    test('each identity appears soon after it unlocks', () {
      for (final k in EnergyKind.values) {
        final from = k.unlockLevel;
        final seen = [
          for (var n = from; n < from + 20; n++)
            ...EnergyAssignment.forLevel(n, 1),
        ];
        expect(seen, contains(k), reason: '$k after level $from');
      }
    });

    test('consecutive levels never share their lead identity', () {
      for (var n = 2; n <= lastLevel; n++) {
        expect(
          EnergyAssignment.forLevel(n, 1).single,
          isNot(EnergyAssignment.forLevel(n - 1, 1).single),
          reason: 'levels ${n - 1} and $n',
        );
      }
    });

    test('levels avoid confusable pairs whenever the unlocks allow', () {
      bool clash(List<EnergyKind> ks) => [
        for (var i = 0; i < ks.length; i++)
          for (var j = i + 1; j < ks.length; j++)
            EnergyKind.confusing(ks[i], ks[j]),
      ].any((c) => c);
      var checked = 0;
      for (var n = 21; n <= lastLevel; n++) {
        for (final channels in [2, 3]) {
          final kinds = EnergyAssignment.forLevel(n, channels);
          final lead = kinds.first;
          final open = EnergyKind.unlockedAt(n).where((k) => k != lead);
          // Is there any clash-free set with this lead?
          final possible = channels == 2
              ? open.any((k) => !EnergyKind.confusing(lead, k))
              : open.any(
                  (a) => open.any((b) => a != b && !clash([lead, a, b])),
                );
          if (!possible) continue;
          checked++;
          expect(clash(kinds), isFalse, reason: 'level $n: $kinds');
        }
      }
      expect(checked, greaterThan(19000));
    });

    test('later worlds lead with their own palette once settled', () {
      for (var w = 1; w < EnergyAssignment.worldPalettes.length; w++) {
        final first = w * EnergyAssignment.levelsPerWorld + 1;
        final leads = {
          for (
            var n = first + EnergyAssignment.freshLevels;
            n < first + 60;
            n++
          )
            EnergyAssignment.forLevel(n, 1).single,
        };
        final palette = EnergyAssignment.worldPalettes[w].toSet();
        expect(leads.difference(palette), isEmpty, reason: 'world ${w + 1}');
      }
    });

    test('the whole campaign shows every identity', () {
      final seen = <EnergyKind>{};
      for (var n = 1; n <= lastLevel; n++) {
        seen.addAll(EnergyAssignment.forLevel(n, 3));
      }
      expect(seen, EnergyKind.values.toSet());
    });

    test('20 worlds of 500 levels', () {
      expect(EnergyAssignment.worldPalettes, hasLength(20));
      expect(EnergyAssignment.worldOf(1), 0);
      expect(EnergyAssignment.worldOf(500), 0);
      expect(EnergyAssignment.worldOf(501), 1);
      expect(EnergyAssignment.worldOf(lastLevel), 19);
    });
  });

  group('EnergyAssignment.forChallenge', () {
    test('is deterministic per id', () {
      expect(
        EnergyAssignment.forChallenge('daily-2026-12-20', 3, 400),
        EnergyAssignment.forChallenge('daily-2026-12-20', 3, 400),
      );
    });

    test('respects the player unlocks', () {
      for (final id in ['a', 'b', 'daily-1', 'daily-2', 'daily-3']) {
        final kinds = EnergyAssignment.forChallenge(id, 2, 5);
        expect(kinds.toSet(), {
          EnergyKind.electricBlue,
          EnergyKind.solarOrange,
        });
      }
    });
  });

  test('each identity is discovered on its unlock level, never on 1', () {
    expect(EnergyKind.discoveredAt(1), isNull);
    expect(EnergyKind.discoveredAt(20), isNull);
    expect(EnergyKind.discoveredAt(21), EnergyKind.plasmaGreen);
    expect(EnergyKind.discoveredAfter(20), EnergyKind.plasmaGreen);
    for (final k in EnergyKind.values.where((k) => k.unlockLevel > 1)) {
      expect(EnergyKind.discoveredAt(k.unlockLevel), k);
    }
  });
}
