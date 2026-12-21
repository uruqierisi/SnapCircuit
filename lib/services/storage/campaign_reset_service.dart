import 'dart:convert';
import 'dart:io';

import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/progression/campaign_reset.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/save_summary.dart';
import 'package:snap_circuit/game/save/save_codec.dart';
import 'package:snap_circuit/game/save/save_format_exception.dart';
import 'package:snap_circuit/services/storage/save_store.dart';

/// Where the one-time campaign reset stands (D-098).
enum ResetPhase {
  /// Never reset, or a reset that never reached the save.
  none,

  /// Reset; the original save can still be restored.
  applied,

  /// The original save was put back.
  restored,

  /// The owner confirmed the reset; restoring is no longer offered.
  confirmed,
}

typedef ResetStatus = ({
  ResetPhase phase,
  SaveSummary current,
  SaveSummary? before,
  SaveSummary? after,
  bool canRestore,
});

/// Why a reset or restore did not happen. The save is unchanged.
final class ResetAborted implements Exception {
  const ResetAborted(this.reason);
  final String reason;

  @override
  String toString() => 'Reset aborted: $reason';
}

/// Decodes save text into a player; throws [SaveFormatException].
typedef SaveDecoder = Future<PlayerState> Function(String text);

/// Runs the owner campaign reset as a recoverable transaction (D-098):
///
/// 1. the exact save text is copied to a backup file, read back and
///    decoded; any mismatch aborts before the save is touched;
/// 2. a journal records the reset as pending;
/// 3. the reset save replaces the current one atomically ([SaveStore]);
/// 4. it is read back and checked, then the journal says applied.
///
/// A crash between 2 and 4 is resolved on the next [status]: the save
/// file is either the original or the reset one, never a mix.
final class CampaignResetService {
  CampaignResetService({
    required this.directory,
    required this.store,
    required this.decode,
    required this.config,
    required this.nowMs,
  });

  final Directory directory;
  final SaveStore store;
  final SaveDecoder decode;
  final EconomyConfig config;
  final int Function() nowMs;

  File get backupFile =>
      File('${directory.path}/save.campaign_reset_backup.json');
  File get journalFile => File('${directory.path}/campaign_reset.json');

  /// The current state, resolving a reset interrupted mid-way.
  Future<ResetStatus> status() async {
    final current = await _loadPrimary();
    var journal = await _readJournal();
    if (journal.phase == ResetPhase.none && journal.pending) {
      final original = await _readBackup();
      final landed =
          CampaignReset.isAtStart(current) &&
          (original == null || !CampaignReset.isAtStart(original));
      journal = (
        phase: landed ? ResetPhase.applied : ResetPhase.none,
        pending: false,
        before: journal.before,
        after: landed ? journal.after : null,
        atMs: journal.atMs,
      );
      await _writeJournal(journal);
    }
    return (
      phase: journal.phase,
      current: _summary(current),
      before: journal.before,
      after: journal.after,
      canRestore:
          journal.phase == ResetPhase.applied && backupFile.existsSync(),
    );
  }

  /// Resets the campaign, keeping everything else. Throws [ResetAborted]
  /// when it cannot be done safely; the save is then unchanged.
  Future<ResetStatus> reset() async {
    final phase = (await _readJournal()).phase;
    if (phase == ResetPhase.applied || phase == ResetPhase.confirmed) {
      throw const ResetAborted('the campaign was already reset');
    }
    final text = await store.readPrimary();
    if (text == null) throw const ResetAborted('there is no save yet');
    final before = await _decodeOrAbort(text, 'the save');
    await _backUp(text, before);
    final after = CampaignReset.apply(before);
    final broken = CampaignReset.violations(before, after);
    if (broken.isNotEmpty) {
      throw ResetAborted('the reset would change ${broken.join(', ')}');
    }
    final summary = (before: _summary(before), after: _summary(after));
    await _writeJournal((
      phase: ResetPhase.none,
      pending: true,
      before: summary.before,
      after: summary.after,
      atMs: nowMs(),
    ));
    await store.write(SaveCodec.encodeText(after));
    final written = await store.readPrimary();
    final reread = written == null ? null : await _tryDecode(written);
    if (reread == null || !_sameSave(reread, after)) {
      await store.write(text);
      await _writeJournal(_settled(ResetPhase.restored, summary));
      throw const ResetAborted('the reset save did not read back');
    }
    await _writeJournal(_settled(ResetPhase.applied, summary));
    return status();
  }

  /// Puts the original save back. Throws [ResetAborted] when there is no
  /// valid backup; the save is then unchanged.
  Future<ResetStatus> restore() async {
    final journal = await _readJournal();
    if (journal.phase != ResetPhase.applied) {
      throw const ResetAborted('there is no reset to undo');
    }
    final text = backupFile.existsSync()
        ? await backupFile.readAsString()
        : null;
    if (text == null) throw const ResetAborted('the backup is missing');
    final original = await _decodeOrAbort(text, 'the backup');
    await store.write(text);
    final written = await store.readPrimary();
    final reread = written == null ? null : await _tryDecode(written);
    if (written != text || reread == null || !_sameSave(reread, original)) {
      throw const ResetAborted('the restored save did not read back');
    }
    await _writeJournal(
      _settled(ResetPhase.restored, (
        before: journal.before,
        after: journal.after,
      )),
    );
    return status();
  }

  /// Records that the owner checked the reset; restoring is no longer
  /// offered (the backup file is kept on the device).
  Future<ResetStatus> confirm() async {
    final journal = await _readJournal();
    if (journal.phase != ResetPhase.applied) {
      throw const ResetAborted('there is no reset to confirm');
    }
    await _writeJournal(
      _settled(ResetPhase.confirmed, (
        before: journal.before,
        after: journal.after,
      )),
    );
    return status();
  }

  Future<void> _backUp(String text, PlayerState before) async {
    await _writeAtomic(backupFile, text);
    final copy = await backupFile.readAsString();
    final decoded = copy == text ? await _tryDecode(copy) : null;
    if (decoded == null || !_sameSave(decoded, before)) {
      throw const ResetAborted('the backup did not validate');
    }
  }

  Future<PlayerState> _loadPrimary() async {
    final text = await store.readPrimary();
    if (text == null) throw const ResetAborted('there is no save yet');
    return _decodeOrAbort(text, 'the save');
  }

  Future<PlayerState?> _readBackup() async => backupFile.existsSync()
      ? _tryDecode(await backupFile.readAsString())
      : null;

  Future<PlayerState> _decodeOrAbort(String text, String what) async =>
      await _tryDecode(text) ?? (throw ResetAborted('$what is unreadable'));

  Future<PlayerState?> _tryDecode(String text) async {
    try {
      return await decode(text);
    } on SaveFormatException {
      return null;
    }
  }

  SaveSummary _summary(PlayerState p) =>
      SaveSummary.of(p, config, nowMs: nowMs());

  static bool _sameSave(PlayerState a, PlayerState b) =>
      SaveCodec.encodeText(a) == SaveCodec.encodeText(b);

  static _Journal _settled(
    ResetPhase phase,
    ({SaveSummary? before, SaveSummary? after}) s,
  ) => (
    phase: phase,
    pending: false,
    before: s.before,
    after: s.after,
    atMs: null,
  );

  Future<_Journal> _readJournal() async {
    const empty = (
      phase: ResetPhase.none,
      pending: false,
      before: null,
      after: null,
      atMs: null,
    );
    if (!journalFile.existsSync()) return empty;
    final Object? json;
    try {
      json = jsonDecode(await journalFile.readAsString());
    } on FormatException {
      return empty;
    }
    if (json is! Map<String, Object?>) return empty;
    final name = json['phase'];
    final atMs = json['atMs'];
    return (
      phase: ResetPhase.values.firstWhere(
        (p) => p.name == name,
        orElse: () => ResetPhase.none,
      ),
      pending: json['pending'] == true,
      before: SaveSummary.fromJson(json['before']),
      after: SaveSummary.fromJson(json['after']),
      atMs: atMs is int ? atMs : null,
    );
  }

  Future<void> _writeJournal(_Journal j) => _writeAtomic(
    journalFile,
    jsonEncode({
      'phase': j.phase.name,
      'pending': j.pending,
      'before': j.before?.toJson(),
      'after': j.after?.toJson(),
      'atMs': j.atMs,
    }),
  );

  static Future<void> _writeAtomic(File file, String text) async {
    await file.parent.create(recursive: true);
    final temp = File('${file.path}.tmp');
    await temp.writeAsString(text, flush: true);
    await temp.rename(file.path);
  }
}

typedef _Journal = ({
  ResetPhase phase,
  bool pending,
  SaveSummary? before,
  SaveSummary? after,
  int? atMs,
});
