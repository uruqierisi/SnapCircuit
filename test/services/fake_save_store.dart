import 'package:snap_circuit/services/storage/save_store.dart';

/// In-memory [SaveStore] that records quarantines and can fail writes.
class FakeSaveStore implements SaveStore {
  String? primary;
  String? backup;
  bool failWrites = false;

  /// Successful writes so far.
  int writes = 0;
  final List<String> quarantined = [];

  @override
  Future<String?> readPrimary() async => primary;

  @override
  Future<String?> readBackup() async => backup;

  @override
  Future<void> write(String text) async {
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
