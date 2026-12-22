import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/board/sig_board_painter.dart';

/// PERF-004: reduced quality drops only the ambient layer; reduced motion
/// (no pulses) implies no ambient layer either.
void main() {
  test('ambient needs both pulses and decoration', () {
    expect(const SigFrame(now: 0).ambient, isTrue);
    expect(const SigFrame(now: 0, decor: false).ambient, isFalse);
    expect(const SigFrame(now: 0, pulses: false).ambient, isFalse);
    expect(const SigFrame(now: 0, decor: false).pulses, isTrue);
  });

  test('the tier wave survives reduced quality, not reduced motion', () {
    expect(const SigFrame(now: 0, decor: false).waves, isTrue);
    expect(const SigFrame(now: 0, pulses: false).waves, isFalse);
  });
}
