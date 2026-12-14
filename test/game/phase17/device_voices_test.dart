import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/progression/device_roster.dart';
import 'package:snap_circuit/services/audio/sig_feedback.dart';

void main() {
  test('every expansion device has its own voice; originals do not', () {
    final voices = <SigSound>{};
    for (final d in DeviceModel.expansion) {
      final v = SigSound.voiceOf(d);
      expect(v, isNotNull, reason: d.name);
      voices.add(v!);
      expect(File('assets/audio/sfx/${v.file}.wav').existsSync(), isTrue);
    }
    expect(voices, hasLength(DeviceModel.expansion.length));
    for (final d in DeviceModel.original) {
      expect(SigSound.voiceOf(d), isNull, reason: d.name);
    }
  });
}
