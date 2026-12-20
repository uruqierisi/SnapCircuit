import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/features/gameplay/sig_level_energy.dart';
import 'package:snap_circuit/game/cosmetics/cosmetic_catalog.dart';
import 'package:snap_circuit/game/cosmetics/cosmetics_state.dart';
import 'package:snap_circuit/game/energy/energy_assignment.dart';
import 'package:snap_circuit/game/energy/energy_kind.dart';

import '../../helpers/pump_app.dart';

void main() {
  final none = CosmeticsState();
  const light = SignaturePalette.light;
  const dark = SignaturePalette.darkMode;

  test('a campaign level shows its assigned identities', () {
    for (final n in [1, 41, 72, 100]) {
      final def = bundledCampaign().byNumber(n)!;
      final e = SigLevelEnergy()
        ..showLevel(def.id, def.puzzle, number: n, unlockedLevel: n);
      final channels = SigLevelEnergy.channelCount(def.puzzle);
      expect(e.kinds, EnergyAssignment.forLevel(n, channels), reason: '$n');
      final p = e.palette(light, none);
      for (var ch = 0; ch < channels; ch++) {
        expect(p.kindOf(ch), e.kinds[ch]);
      }
    }
  });

  test('the palette is memoised (the board keeps its cached rasters)', () {
    final def = bundledCampaign().byNumber(72)!;
    final e = SigLevelEnergy()
      ..showLevel(def.id, def.puzzle, number: 72, unlockedLevel: 72);
    final first = e.palette(dark, none);
    expect(identical(e.palette(dark, none), first), isTrue);
    // A retry of the same level keeps everything.
    e.showLevel(def.id, def.puzzle, number: 72, unlockedLevel: 90);
    expect(identical(e.palette(dark, none), first), isTrue);
    // A theme switch restyles, but the identities stay.
    final switched = e.palette(light, none);
    expect(identical(switched, first), isFalse);
    expect(switched.energyKinds, first.energyKinds);
  });

  test('a new level gets its own identities', () {
    final a = bundledCampaign().byNumber(41)!;
    final b = bundledCampaign().byNumber(42)!;
    final e = SigLevelEnergy()
      ..showLevel(a.id, a.puzzle, number: 41, unlockedLevel: 42);
    final first = e.kinds;
    e.showLevel(b.id, b.puzzle, number: 42, unlockedLevel: 42);
    expect(e.kinds.first, isNot(first.first));
  });

  test('a daily challenge uses the player unlocks', () {
    final def = bundledCampaign().byNumber(72)!;
    final e = SigLevelEnergy()
      ..showLevel(
        'daily-2026-12-20',
        def.puzzle,
        number: null,
        unlockedLevel: 5,
      );
    // Level 72 has three channels but only two identities are open, so
    // the open two come first and the third is the next to unlock.
    expect(e.kinds.take(2).toSet(), {
      EnergyKind.electricBlue,
      EnergyKind.solarOrange,
    });
    expect(e.kinds.toSet(), hasLength(e.kinds.length));
  });

  test('an equipped energy palette keeps its own colours', () {
    final def = bundledCampaign().byNumber(41)!;
    final id = CosmeticCatalog.palettes.first.id;
    final looks = CosmeticsState(
      owned: {id},
      equipped: {CosmeticCategory.palette: id},
    );
    final e = SigLevelEnergy()
      ..showLevel(def.id, def.puzzle, number: 41, unlockedLevel: 41);
    final p = e.palette(light, looks);
    expect(p.energyKinds, isNull);
    expect(p.energy.toSet(), light.energy.toSet());
  });
}
