import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Rule modules must stay pure Dart (ARCHITECTURE §2, TDD §1) so they run
/// in isolates and `dart run` tools and remain unit-testable.
///
/// Allowlist: a pure module may import only the listed `dart:` libraries,
/// files of pure modules, and same-folder relative files. Anything else
/// (Flutter, Flame, Riverpod, plugins, app/features/services code, dart:ui,
/// dart:io, escaping relative paths) fails.
const pureModules = [
  'ads',
  'analytics',
  'milestones',
  'purchases',
  'boosters',
  'circuit',
  'connectivity',
  'cosmetics',
  'daily',
  'economy',
  'energy',
  'events',
  'feel',
  'generation',
  'levels',
  'progression',
  'save',
  'solver',
  'state',
];

const _allowedDartLibraries = {
  'dart:async',
  'dart:collection',
  'dart:convert',
  'dart:isolate',
  'dart:math',
  'dart:typed_data',
};

final _directive = RegExp(
  r'''^\s*(?:import|export)\s+['"]([^'"]+)['"]''',
  multiLine: true,
);

/// Returns the URIs in [source] that a pure module may not use.
List<String> forbiddenUris(String source) => [
  for (final match in _directive.allMatches(source))
    if (!_isAllowed(match.group(1)!)) match.group(1)!,
];

bool _isAllowed(String uri) {
  if (uri.startsWith('dart:')) return _allowedDartLibraries.contains(uri);
  const prefix = 'package:snap_circuit/game/';
  if (uri.startsWith(prefix)) {
    final module = uri.substring(prefix.length).split('/').first;
    return pureModules.contains(module);
  }
  if (uri.contains(':')) return false; // any other package or scheme
  return !uri.contains('/'); // same-folder relative file only
}

void main() {
  group('purity rule', () {
    test('accepts pure imports', () {
      expect(
        forbiddenUris('''
import 'dart:math';
import 'package:snap_circuit/game/circuit/tile.dart';
export 'board.dart';
'''),
        isEmpty,
      );
    });

    test('rejects Flutter, Flame, plugins, app layers and escapes', () {
      expect(
        forbiddenUris('''
import 'package:flutter/foundation.dart';
import 'package:flame/game.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:snap_circuit/app/app.dart';
import 'package:snap_circuit/game/engine/smoke_test_game.dart';
import 'dart:ui';
import 'dart:io';
import '../../app/app.dart';
'''),
        hasLength(9),
      );
    });
  });

  for (final module in pureModules) {
    test('lib/game/$module uses only pure imports', () {
      final dir = Directory('lib/game/$module');
      expect(dir.existsSync(), isTrue, reason: '$module is missing');
      final offenders = <String>[];
      for (final file in dir.listSync(recursive: true).whereType<File>()) {
        if (!file.path.endsWith('.dart')) continue;
        for (final uri in forbiddenUris(file.readAsStringSync())) {
          offenders.add('${file.path}: $uri');
        }
      }
      expect(offenders, isEmpty);
    });
  }
}
