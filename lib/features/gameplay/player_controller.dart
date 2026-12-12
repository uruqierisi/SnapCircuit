import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/levels/campaign.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/state/game_session.dart';
import 'package:snap_circuit/services/content/campaign_loader.dart';
import 'package:snap_circuit/services/storage/save_repository.dart';

/// Must be overridden at the composition root (see `main.dart`).
final saveRepositoryProvider = Provider<SaveRepository>(
  (ref) => throw UnimplementedError(
    'saveRepositoryProvider must be overridden in ProviderScope',
  ),
);

/// Economy values (GDD defaults until balancing, Phase 11).
final economyConfigProvider = Provider<EconomyConfig>(
  (ref) => EconomyConfig.standard,
);

/// UTC epoch milliseconds; overridden in tests.
final clockProvider = Provider<int Function()>(
  (ref) =>
      () => DateTime.now().toUtc().millisecondsSinceEpoch,
);

/// The loaded player and how the save was read.
typedef PlayerSnapshot = ({
  PlayerState player,
  SaveLoadSource loadedFrom,
  bool discardedAttempt,
});

/// Owns [PlayerState] for the app and persists every committed change
/// before exposing it (TDD §4, §7). Play resumes from the saved attempt.
class PlayerController extends AsyncNotifier<PlayerSnapshot> {
  @override
  Future<PlayerSnapshot> build() async {
    final campaign = await ref.watch(campaignProvider.future);
    final loaded = await ref.read(saveRepositoryProvider).load(campaign);
    final player = loaded.state.refreshLives(
      ref.read(economyConfigProvider),
      nowMs: ref.read(clockProvider)(),
    );
    return (
      player: player,
      loadedFrom: loaded.source,
      discardedAttempt: loaded.discardedAttempt,
    );
  }

  /// Starts (or retries) campaign level [number].
  Future<PlayerOutcome> startLevel(int number) => _commit(
    (player, campaign, config, now) =>
        player.startLevel(campaign, number, config, nowMs: now),
  );

  /// Applies a session command result to the active attempt. Rejected
  /// commands change nothing and are not saved.
  Future<PlayerOutcome?> applySession(SessionResult result) async {
    switch (result) {
      case SessionRejected():
        return null;
      case SessionAccepted(:final session):
        return _commit((player, _, _, _) => player.updateSession(session));
    }
  }

  /// Settles a finished attempt (reward, stars, or life) exactly once.
  Future<PlayerOutcome> settle() => _commit(
    (player, campaign, config, now) =>
        player.settle(campaign, config, nowMs: now),
  );

  /// Commands run one at a time, in call order, each on the state the
  /// previous one saved.
  Future<void> _queue = Future<void>.value();

  Future<PlayerOutcome> _commit(
    PlayerOutcome Function(PlayerState, Campaign, EconomyConfig, int) change,
  ) {
    final run = _queue.then((_) => _apply(change));
    // The next command waits for this one; its error still reaches the
    // caller through [run].
    _queue = run.then<void>((_) {}, onError: (Object _) {});
    return run;
  }

  Future<PlayerOutcome> _apply(
    PlayerOutcome Function(PlayerState, Campaign, EconomyConfig, int) change,
  ) async {
    final current = await future;
    final campaign = await ref.read(campaignProvider.future);
    final outcome = change(
      current.player,
      campaign,
      ref.read(economyConfigProvider),
      ref.read(clockProvider)(),
    );
    if (outcome case PlayerUpdated(state: final next)) {
      // Persist first: the UI never shows a state that is not saved.
      await ref.read(saveRepositoryProvider).save(next);
      state = AsyncData((
        player: next,
        loadedFrom: current.loadedFrom,
        discardedAttempt: current.discardedAttempt,
      ));
    } else {
      debugPrint('Player command refused: $outcome');
    }
    return outcome;
  }
}

final playerControllerProvider =
    AsyncNotifierProvider<PlayerController, PlayerSnapshot>(
      PlayerController.new,
    );
