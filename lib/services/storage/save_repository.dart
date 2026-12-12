import 'package:flutter/foundation.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/levels/campaign.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/save/save_codec.dart';
import 'package:snap_circuit/game/save/save_format_exception.dart';
import 'package:snap_circuit/services/storage/save_store.dart';

/// How a load went, so the app can tell the player when something was
/// recovered or reset.
enum SaveLoadSource {
  /// No save existed: a new player.
  fresh,

  /// The current save was read.
  primary,

  /// The current save was unreadable; the previous good one was used.
  backup,

  /// Neither save was readable: a new player, the bad file kept aside.
  resetAfterCorruption,
}

typedef SaveLoadResult = ({
  PlayerState state,
  SaveLoadSource source,
  bool discardedAttempt,
});

/// Loads and saves [PlayerState] with backup fallback (TDD §7).
final class SaveRepository {
  /// [nowMs] returns UTC epoch milliseconds (injected for tests).
  SaveRepository(this._store, this._config, this._nowMs);

  final SaveStore _store;
  final EconomyConfig _config;
  final int Function() _nowMs;

  Future<SaveLoadResult> load(Campaign campaign) async {
    final primary = await _store.readPrimary();
    final fromPrimary = _tryDecode(primary, campaign, 'primary');
    if (fromPrimary != null) {
      return (
        state: fromPrimary.state,
        source: SaveLoadSource.primary,
        discardedAttempt: fromPrimary.discardedAttempt,
      );
    }
    final fromBackup = _tryDecode(
      await _store.readBackup(),
      campaign,
      'backup',
    );
    if (fromBackup != null) {
      return (
        state: fromBackup.state,
        source: SaveLoadSource.backup,
        discardedAttempt: fromBackup.discardedAttempt,
      );
    }
    final fresh = PlayerState.initial(_config, nowMs: _nowMs());
    if (primary == null) {
      return (
        state: fresh,
        source: SaveLoadSource.fresh,
        discardedAttempt: false,
      );
    }
    final kept = await _store.quarantine(nowMs: _nowMs());
    debugPrint('Save unreadable; reset to a new player. Kept at $kept');
    return (
      state: fresh,
      source: SaveLoadSource.resetAfterCorruption,
      discardedAttempt: false,
    );
  }

  Future<void> save(PlayerState state) =>
      _store.write(SaveCodec.encodeText(state));

  static LoadedSave? _tryDecode(String? text, Campaign campaign, String which) {
    if (text == null) return null;
    try {
      return SaveCodec.decodeText(text, campaign);
    } on SaveFormatException catch (e) {
      debugPrint('Save ($which) rejected: $e');
      return null;
    }
  }
}
