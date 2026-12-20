import 'dart:math' as math;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/energy/energy_tones.dart';
import 'package:snap_circuit/game/board/channel_symbol.dart';
import 'package:snap_circuit/game/energy/energy_kind.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

double _hueGap(Color a, Color b) {
  final d = (HSVColor.fromColor(a).hue - HSVColor.fromColor(b).hue).abs();
  return math.min(d, 360 - d);
}

/// Machado et al. (2009) full-severity simulation matrices (linear RGB).
const _cvd = <String, List<List<double>>>{
  'protan': [
    [0.152286, 1.052583, -0.204868],
    [0.114503, 0.786281, 0.099216],
    [-0.003882, -0.048116, 1.051998],
  ],
  'deutan': [
    [0.367322, 0.860646, -0.227968],
    [0.280085, 0.672501, 0.047413],
    [-0.011820, 0.042940, 0.968881],
  ],
  'tritan': [
    [1.255528, -0.076749, -0.178779],
    [-0.078411, 0.930809, 0.147602],
    [0.004733, 0.691367, 0.303900],
  ],
};

double _linear(double c) =>
    c <= 0.04045 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();

List<double> _lab(List<double> rgb) {
  final [r, g, b] = rgb;
  final x = (0.4124 * r + 0.3576 * g + 0.1805 * b) / 0.95047;
  final y = 0.2126 * r + 0.7152 * g + 0.0722 * b;
  final z = (0.0193 * r + 0.1192 * g + 0.9505 * b) / 1.08883;
  double f(double t) =>
      t > 0.008856 ? math.pow(t, 1 / 3).toDouble() : 7.787 * t + 16 / 116;
  return [116 * f(y) - 16, 500 * (f(x) - f(y)), 200 * (f(y) - f(z))];
}

/// CIE76 distance between [a] and [b] as seen with deficiency [m]
/// (null: typical vision).
double _seen(Color a, Color b, String? m) {
  List<double> sim(Color c) {
    final v = [_linear(c.r), _linear(c.g), _linear(c.b)];
    final mat = m == null ? null : _cvd[m];
    if (mat == null) return v;
    return [
      for (final row in mat)
        (row[0] * v[0] + row[1] * v[1] + row[2] * v[2]).clamp(0.0, 1.0),
    ];
  }

  final la = _lab(sim(a));
  final lb = _lab(sim(b));
  return math.sqrt(
    math.pow(la[0] - lb[0], 2) +
        math.pow(la[1] - lb[1], 2) +
        math.pow(la[2] - lb[2], 2),
  );
}

void main() {
  const themes = {
    'light': SignaturePalette.light,
    'dark': SignaturePalette.darkMode,
  };

  for (final MapEntry(key: name, value: p) in themes.entries) {
    group('$name energy tones', () {
      final tones = {
        for (final k in EnergyKind.values) k: EnergyTones.of(k, dark: p.dark),
      };

      test('eight distinct lights and bodies', () {
        expect({for (final t in tones.values) t.light}, hasLength(8));
        expect({for (final t in tones.values) t.body}, hasLength(8));
      });

      // WCAG 1.4.11: graphical objects need 3:1 against what is around.
      test('light glows against the conductor casing', () {
        for (final MapEntry(key: k, value: t) in tones.entries) {
          expect(
            _contrast(t.light, p.casing),
            greaterThanOrEqualTo(3),
            reason: '$k',
          );
        }
      });

      test('powered faces stand out from idle tiles', () {
        for (final MapEntry(key: k, value: t) in tones.entries) {
          expect(
            _contrast(t.body, p.tileFace),
            greaterThanOrEqualTo(1.8),
            reason: '$k',
          );
          expect(
            HSVColor.fromColor(p.tileFace).saturation,
            lessThan(HSVColor.fromColor(t.body).saturation - 0.05),
            reason: '$k',
          );
        }
      });

      test('the inner highlight reads on the powered face', () {
        for (final MapEntry(key: k, value: t) in tones.entries) {
          expect(
            _contrast(t.core, t.body),
            greaterThanOrEqualTo(3),
            reason: '$k',
          );
        }
      });

      test('Reactor Red is not the danger red', () {
        final red = tones[EnergyKind.reactorRed]!.light;
        expect(_hueGap(red, p.danger), greaterThanOrEqualTo(10));
      });

      test('Golden Energy is not the coin gold', () {
        final gold = tones[EnergyKind.goldenEnergy]!.light;
        expect(_hueGap(gold, p.coin), greaterThanOrEqualTo(7));
      });

      test('pairs not marked confusable survive colour blindness', () {
        const kinds = EnergyKind.values;
        for (var i = 0; i < kinds.length; i++) {
          for (var j = i + 1; j < kinds.length; j++) {
            final (a, b) = (kinds[i], kinds[j]);
            if (EnergyKind.confusing(a, b)) continue;
            for (final m in [null, 'protan', 'deutan', 'tritan']) {
              expect(
                _seen(tones[a]!.light, tones[b]!.light, m),
                greaterThanOrEqualTo(17),
                reason: '$a / $b ($m)',
              );
            }
          }
        }
      });
    });
  }

  group('SignaturePalette.withEnergy', () {
    const kinds = [EnergyKind.reactorRed, EnergyKind.cryoCyan];

    test('channels take their identity colours, the rest is unchanged', () {
      for (final base in themes.values) {
        final p = base.withEnergy(kinds);
        for (var ch = 0; ch < kinds.length; ch++) {
          final t = EnergyTones.of(kinds[ch], dark: base.dark);
          expect(p.energyOf(ch), t.light);
          expect(p.energyBodyOf(ch), t.body);
          expect(p.coreOf(ch), t.core);
          expect(p.kindOf(ch), kinds[ch]);
        }
        expect(p.text, base.text);
        expect(p.danger, base.danger);
        expect(p.coin, base.coin);
        expect(p.tileFace, base.tileFace);
        expect(p.core, base.core);
      }
    });

    test('no identities: the palette itself', () {
      const p = SignaturePalette.darkMode;
      expect(identical(p.withEnergy(const []), p), isTrue);
      expect(p.kindOf(0), isNull);
      expect(p.coreOf(2), p.core);
    });

    test('a theme switch keeps the identities', () {
      final light = SignaturePalette.light.withEnergy(kinds);
      final dark = SignaturePalette.darkMode.withEnergy(kinds);
      expect(light.energyKinds, dark.energyKinds);
      expect(light.energyOf(0), isNot(dark.energyOf(0)));
    });

    test('each identity keeps its own shape on every level', () {
      final p = SignaturePalette.light.withEnergy(kinds);
      expect(
        ChannelSymbol.of(p, 0),
        ChannelSymbol.values[EnergyKind.reactorRed.symbol],
      );
      expect(
        ChannelSymbol.of(p, 1),
        ChannelSymbol.values[EnergyKind.cryoCyan.symbol],
      );
      expect(
        ChannelSymbol.of(SignaturePalette.light, 1),
        ChannelSymbol.forChannel(1),
      );
    });
  });
}
