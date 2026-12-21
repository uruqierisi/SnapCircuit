import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Phase 18F §24: internal tools (the QA launcher and its presets, the
/// design lab) are separate entry points. The release builds
/// `lib/main.dart`, so nothing it imports, directly or not, may reach them.
void main() {
  final package = RegExp(r"""^import 'package:snap_circuit/([^']+)';""");

  Set<String> reachable(String start) {
    final seen = <String>{};
    final queue = [start];
    while (queue.isNotEmpty) {
      final path = queue.removeLast();
      if (!seen.add(path)) continue;
      for (final line in File('lib/$path').readAsLinesSync()) {
        final m = package.firstMatch(line);
        if (m != null) queue.add(m.group(1)!);
      }
    }
    return seen;
  }

  test('the release entry point never reaches QA or lab code', () {
    final files = reachable('main.dart');
    expect(files, contains('app/composition.dart'));
    expect(files.where((f) => f.startsWith('qa/')), isEmpty);
    expect(files.where((f) => f.startsWith('design_lab/')), isEmpty);
  });

  test('the QA launcher runs the production wiring', () {
    expect(reachable('qa/qa_main.dart'), contains('app/composition.dart'));
  });
}
