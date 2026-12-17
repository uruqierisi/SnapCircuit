import 'dart:ui';

import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';
import 'package:snap_circuit/game/state/game_session.dart';

import 'prod_support.dart';

/// Phase 18 emulator QA: every check is printed as `QA PASS|FAIL id:
/// detail` (the host collects them into the QA matrix) and the test
/// fails at the end if any check failed, so a recording is never cut
/// short by the first mismatch.
final List<String> qaLines = [];

void check(String id, bool ok, String detail) {
  final line = 'QA ${ok ? 'PASS' : 'FAIL'} $id: $detail';
  debugPrint(line);
  qaLines.add(line);
}

/// A measurement, not a verdict.
void note(String id, String detail) {
  final line = 'QA NOTE $id: $detail';
  debugPrint(line);
  qaLines.add(line);
}

/// Asks the host for a full-resolution screenshot and holds still.
Future<void> shot(WidgetTester tester, String name) async {
  debugPrint('SCENE shot $name');
  await run(tester, const Duration(milliseconds: 1800));
}

void expectNoQaFailures() {
  final failed = qaLines.where((l) => l.startsWith('QA FAIL')).toList();
  expect(failed, isEmpty, reason: failed.join('\n'));
}

/// The board assembly (frame and devices) on screen, after the result
/// lift: its global rectangle.
Rect boardOnScreen(WidgetTester tester) {
  final box = tester.renderObject<RenderBox>(boardFinder());
  final a = boardOf(tester).layout.assembly;
  return Rect.fromPoints(
    box.localToGlobal(a.topLeft),
    box.localToGlobal(a.bottomRight),
  );
}

/// The board's share of the screen width (0…1).
double boardShare(WidgetTester tester) {
  final screen = tester.view.physicalSize.width / tester.view.devicePixelRatio;
  return boardOnScreen(tester).width / screen;
}

/// Powered and required receivers of [session], from the pure analysis.
(int, int) poweredOf(GameSession session) {
  final analysis = CircuitAnalyzer.analyze(session.puzzle);
  final required = session.puzzle.receivers.where((r) => r.required).toList();
  final done = required
      .where((r) => analysis.receiverState(r.id) == ReceiverState.powered)
      .length;
  return (done, required.length);
}

/// Collects engine frame timings between [start] and [stop].
final class FrameStats {
  final List<FrameTiming> _frames = [];

  void _add(List<FrameTiming> t) => _frames.addAll(t);

  void start() {
    _frames.clear();
    SchedulerBinding.instance.addTimingsCallback(_add);
  }

  String stop() {
    SchedulerBinding.instance.removeTimingsCallback(_add);
    if (_frames.isEmpty) return 'no frames';
    List<int> sorted(Duration Function(FrameTiming) f) =>
        _frames.map((t) => f(t).inMicroseconds).toList()..sort();
    final build = sorted((t) => t.buildDuration);
    final raster = sorted((t) => t.rasterDuration);
    final total = sorted((t) => t.totalSpan);
    String p(List<int> v, double q) =>
        (v[((v.length - 1) * q).round()] / 1000).toStringAsFixed(1);
    final slow = total.where((us) => us > 16667).length;
    return 'frames ${_frames.length}, build p50/p95 ${p(build, .5)}/'
        '${p(build, .95)} ms, raster p50/p95/max ${p(raster, .5)}/'
        '${p(raster, .95)}/${p(raster, 1)} ms, total p95 ${p(total, .95)} '
        'ms, over 16.7 ms: $slow '
        '(${(100 * slow / _frames.length).toStringAsFixed(1)} %)';
  }
}
