import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/cosmetic_looks.dart';
import 'package:snap_circuit/game/cosmetics/cosmetic_catalog.dart';
import 'package:snap_circuit/game/cosmetics/cosmetics_state.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

/// Every cosmetic keeps the board's accessibility rules (Phase 17.9,
/// D-073), in Light and Dark, alone and combined with every other slot.
void main() {
  const bases = {
    'light': SignaturePalette.light,
    'dark': SignaturePalette.darkMode,
  };

  // Every board theme × world skin × energy palette (plus "none" each).
  Iterable<(String, SignaturePalette)> combos(SignaturePalette base) sync* {
    for (final b in [null, ...CosmeticCatalog.boards]) {
      for (final w in [null, ...CosmeticCatalog.worlds]) {
        for (final e in [null, ...CosmeticCatalog.palettes]) {
          final state = CosmeticsState(
            owned: {?b?.id, ?w?.id, ?e?.id},
            equipped: {
              CosmeticCategory.board: ?b?.id,
              CosmeticCategory.world: ?w?.id,
              CosmeticCategory.palette: ?e?.id,
            },
          );
          yield (
            '${b?.id}/${w?.id}/${e?.id}',
            CosmeticLooks.palette(base, state),
          );
        }
      }
    }
  }

  for (final MapEntry(key: name, value: base) in bases.entries) {
    test('$name: every combination keeps contrast and channel identity', () {
      var checked = 0;
      for (final (id, p) in combos(base)) {
        checked++;
        expect(
          _contrast(p.inlay, p.tileFace),
          greaterThanOrEqualTo(3),
          reason: id,
        );
        expect(
          _contrast(p.textOnTray, p.tray),
          greaterThanOrEqualTo(4.5),
          reason: id,
        );
        for (final bg in [p.backgroundTop, p.backgroundBottom]) {
          expect(_contrast(p.text, bg), greaterThanOrEqualTo(4.5), reason: id);
          expect(
            _contrast(p.textMuted, bg),
            greaterThanOrEqualTo(4.5),
            reason: id,
          );
        }
        for (final body in p.energyBody) {
          expect(
            _contrast(body, p.tileFace),
            greaterThanOrEqualTo(1.8),
            reason: id,
          );
          expect(
            HSVColor.fromColor(p.tileFace).saturation,
            lessThan(HSVColor.fromColor(body).saturation - 0.05),
            reason: id,
          );
        }
        final tray = HSVColor.fromColor(p.tray);
        expect(tray.saturation, greaterThan(0.25), reason: id);
        expect(tray.value, inInclusiveRange(0.1, 0.5), reason: id);
        // The same six colours: only their order changes.
        expect(p.energy.toSet(), base.energy.toSet(), reason: id);
        expect(p.energyBody.toSet(), base.energyBody.toSet(), reason: id);
        // Status and UI colours are never restyled.
        expect(p.text, base.text);
        expect(p.danger, base.danger);
        expect(p.lockedBody, base.lockedBody);
      }
      expect(checked, 7 * 21 * 9);
    });
  }

  test('every frame, board, palette and world item has a look', () {
    for (final f in CosmeticCatalog.frames) {
      expect(CosmeticLooks.frame(f.id), isNotNull, reason: f.id);
    }
    for (final b in CosmeticCatalog.boards) {
      expect(
        CosmeticLooks.board(SignaturePalette.light, b.id),
        isNot(same(SignaturePalette.light)),
        reason: b.id,
      );
    }
    for (final e in CosmeticCatalog.palettes) {
      expect(
        CosmeticLooks.energy(SignaturePalette.light, e.id).core,
        isNot(SignaturePalette.light.core),
        reason: e.id,
      );
    }
    final firsts = {
      for (final e in CosmeticCatalog.palettes)
        CosmeticLooks.energy(SignaturePalette.light, e.id).energy.first,
    };
    expect(firsts.length, greaterThanOrEqualTo(5));
    for (final v in CosmeticCatalog.victories) {
      expect(
        CosmeticLooks.victory(v.id, SignaturePalette.light).$1,
        isNot(VictoryStyle.classic),
        reason: v.id,
      );
    }
    expect(CosmeticLooks.frame(null), isNull);
  });
}
