import 'dart:io';

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/design_lab/board/lab_scene.dart';
import 'package:snap_circuit/game/board/channel_symbol.dart';
import 'package:snap_circuit/game/board/sig_energy.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';

import '../helpers/pump_app.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

const _palettes = {
  'light': SignaturePalette.light,
  'dark': SignaturePalette.darkMode,
};

void main() {
  group('Concept D theme consistency', () {
    test('both themes define the same families', () {
      const l = SignaturePalette.light;
      const d = SignaturePalette.darkMode;
      expect(l.materials.length, d.materials.length);
      expect(l.energy.length, d.energy.length);
      expect(l.materials.length, greaterThanOrEqualTo(6));
      expect(l.dark, isFalse);
      expect(d.dark, isTrue);
    });

    for (final MapEntry(key: name, value: p) in _palettes.entries) {
      test('$name: text meets WCAG AA on its surfaces', () {
        for (final bg in [p.surface, p.backgroundTop, p.backgroundBottom]) {
          expect(_contrast(p.text, bg), greaterThanOrEqualTo(4.5));
          expect(_contrast(p.textMuted, bg), greaterThanOrEqualTo(4.5));
        }
        expect(_contrast(p.textOnTray, p.tray), greaterThanOrEqualTo(4.5));
        expect(_contrast(p.onAccent, p.accent), greaterThanOrEqualTo(4.5));
      });

      test('$name: idle conductors stand out from their tile faces', () {
        expect(_contrast(p.inlay, p.tileFace), greaterThanOrEqualTo(3));
        expect(_contrast(p.lockedInlay, p.lockedBody), greaterThanOrEqualTo(3));
      });

      test('$name: powered energy reads against its casing and face', () {
        for (final e in p.energy) {
          expect(_contrast(e, p.casing), greaterThanOrEqualTo(3));
        }
        for (final body in p.energyBody) {
          // The dark casing frames the lit trace on every powered face.
          expect(_contrast(p.casing, body), greaterThanOrEqualTo(3));
        }
      });

      test('$name: powering a tile is a dramatic, visible change', () {
        for (final body in p.energyBody) {
          expect(_contrast(body, p.tileFace), greaterThanOrEqualTo(1.8));
          expect(HSVColor.fromColor(body).saturation, greaterThan(0.6));
        }
        // Unpowered tiles are one neutral module, calmer than any channel.
        final idle = HSVColor.fromColor(p.tileFace).saturation;
        for (final body in p.energyBody) {
          expect(idle, lessThan(HSVColor.fromColor(body).saturation - 0.05));
        }
      });

      test('$name: locked tiles differ from playable tiles', () {
        expect(HSVColor.fromColor(p.lockedBody).saturation, lessThan(0.35));
        expect(_contrast(p.lockedBody, p.tileFace), greaterThanOrEqualTo(1.5));
      });

      test('$name: the board tray is never white, grey or black', () {
        final hsv = HSVColor.fromColor(p.tray);
        expect(hsv.saturation, greaterThan(0.25));
        expect(hsv.value, inInclusiveRange(0.1, 0.5));
      });
    }

    test('channel identity has a shape for every channel', () {
      final shapes = {
        for (var i = 0; i < SignaturePalette.light.energy.length; i++)
          ChannelSymbol.forChannel(i),
      };
      expect(shapes.length, greaterThanOrEqualTo(4));
    });

    test('tile colour never decides ownership: every channel has its own '
        'powered face and UI accents are not energy colours', () {
      for (final p in _palettes.values) {
        expect(p.energyBody.toSet().length, p.energyBody.length);
        expect(p.energyBody.length, p.energy.length);
        for (final m in p.materials) {
          expect(p.energy, isNot(contains(m)));
        }
      }
    });
  });

  group('Energy follows the engine', () {
    final campaign = bundledCampaign();

    test('only tiles the analysis powers ever light', () {
      for (final n in [1, 20, 41, 64, 100]) {
        final s = LabScene.start(campaign.byNumber(n)!).afterSolutionTaps(-1);
        final e = SigEnergy()..update(s, 0, instant: true);
        for (final p in s.board.positions) {
          final (lit, flow) = e.tile(p, 1);
          final powered = s.analysis.channelsAt(p);
          expect(lit > 0, powered.isNotEmpty, reason: 'level $n $p');
          if (flow != null && powered.isNotEmpty) {
            expect(flow.channel, powered.first.value);
          }
        }
      }
    });

    test('new energy travels outward by flow depth and settles', () {
      final level = campaign.byNumber(20)!;
      final before = LabScene.start(level).afterSolutionTaps(-1);
      final e = SigEnergy()..update(before, 0, instant: true);
      final last = before.solutionTaps().last;
      final turned = before.tap(last);
      e.update(turned, 10);
      expect(e.settleIn(10), greaterThan(0));
      final depths = <int, double>{};
      for (final p in turned.board.positions) {
        final (_, flow) = e.tile(p, 10);
        final d = turned.analysis.flowDepthAt(p);
        if (flow != null && flow.on >= 10 && d != null) depths[d] = flow.on;
      }
      final ordered = depths.keys.toList()..sort();
      for (var i = 1; i < ordered.length; i++) {
        expect(depths[ordered[i]], greaterThan(depths[ordered[i - 1]]!));
      }
      expect(e.settleIn(100), 0);
      expect(turned.solved, isTrue);
      expect(e.due(100), contains(SigCue.connect));
    });

    test('disconnected tiles fade out instead of vanishing', () {
      final level = campaign.byNumber(20)!;
      final solved = LabScene.start(level).afterSolutionTaps(1 << 20);
      final e = SigEnergy()..update(solved, 0, instant: true);
      final p = solved.board.positions.firstWhere(
        (q) =>
            solved.analysis.isPowered(q) &&
            !solved.tap(q).analysis.isPowered(q),
      );
      e.update(solved.tap(p), 5);
      final (soon, _) = e.tile(p, 5.05);
      final (later, _) = e.tile(p, 6);
      expect(soon, greaterThan(0));
      expect(later, 0);
    });

    test('reduced motion settles instantly', () {
      final level = campaign.byNumber(20)!;
      final s = LabScene.start(level).afterSolutionTaps(1 << 20);
      final e = SigEnergy()..update(s, 3, instant: true);
      expect(e.settleIn(3), 0);
      expect(e.due(3), isEmpty);
    });
  });

  group('Preview isolation', () {
    test('the lab never touches saves, progression or production '
        'services', () {
      // Since Phase 5.5 the lab is a harness over the production
      // presentation (D-055): it may render production widgets and the
      // read-only progress view, but never player data or its storage.
      const forbidden = [
        'game/save/',
        'progression/player_state.dart',
        'progression/progress_state.dart',
        'services/storage/',
        '_controller.dart',
        'shared_preferences',
        'path_provider',
      ];
      final files = Directory('lib/design_lab')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'));
      for (final f in files) {
        final imports = f.readAsLinesSync().where(
          (l) => l.startsWith('import '),
        );
        for (final line in imports) {
          for (final bad in forbidden) {
            expect(line.contains(bad), isFalse, reason: '${f.path}: $line');
          }
        }
      }
    });

    test('production code never imports the lab', () {
      final files = Directory('lib')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'))
          .where((f) => !f.path.replaceAll(r'\', '/').contains('design_lab'));
      for (final f in files) {
        expect(
          f.readAsStringSync().contains('design_lab/'),
          isFalse,
          reason: f.path,
        );
      }
    });

    test('Concept D files stay under 400 lines', () {
      final files = [
        for (final dir in const [
          'lib/design_lab/signature',
          'lib/game/board',
          'lib/shared/signature',
          'lib/features',
        ])
          ...Directory(dir).listSync(recursive: true).whereType<File>(),
      ].where((f) => f.path.endsWith('.dart'));
      for (final f in files) {
        expect(f.readAsLinesSync().length, lessThan(400), reason: f.path);
      }
    });
  });

  test('GridPosition import stays used', () {
    expect(const GridPosition(0, 0), const GridPosition(0, 0));
  });
}
