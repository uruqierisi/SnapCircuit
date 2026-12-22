import 'dart:async';

import 'package:snap_circuit/services/storage/save_store.dart';

/// In-memory [SaveStore] that records quarantines and can fail writes.
class FakeSaveStore implements SaveStore {
  String? primary;
  String? backup;
  bool failWrites = false;

  /// When set, writes wait for it: a slow disk, so a test can look at the
  /// frames drawn while a save is still landing (Phase 18F.1 §7).
  Completer<void>? writeGate;

  /// Successful writes so far.
  int writes = 0;
  final List<String> quarantined = [];

  @override
  Future<String?> readPrimary() async => primary;

  @override
  Future<String?> readBackup() async => backup;

  @override
  Future<void> write(String text) async {
    final gate = writeGate;
    if (gate != null) await gate.future;
    if (failWrites) throw const DiskFull();
    backup = primary;
    primary = text;
    writes++;
  }

  @override
  Future<String?> quarantine({required int nowMs}) async {
    final current = primary;
    if (current == null) return null;
    quarantined.add(current);
    primary = null;
    return 'corrupt-$nowMs';
  }
}

/// Simulated storage failure.
final class DiskFull implements Exception {
  const DiskFull();
}
