import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snap_circuit/features/daily/daily_providers.dart';
import 'package:snap_circuit/features/events/event_providers.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/levels/campaign.dart';
import 'package:snap_circuit/game/levels/level_definition.dart';
import 'package:snap_circuit/game/progression/daily_state.dart';
import 'package:snap_circuit/game/progression/player_ads.dart';
import 'package:snap_circuit/game/progression/player_daily.dart';
import 'package:snap_circuit/game/progression/player_events.dart';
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
    // Read, not watched: loading a segment later must never reload the
    // player from disk.
    final campaign = await ref.read(campaignProvider.future);
    final loaded = await ref
        .read(saveRepositoryProvider)
        .load(
          campaign,
          prepare: (levels) =>
              ref.read(campaignProvider.notifier).ensure(levels),
        );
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

  /// Starts (or retries) campaign level [number], loading its segment
  /// (and the next level's) first.
  Future<PlayerOutcome> startLevel(int number) async {
    await ref.read(campaignProvider.notifier).ensure([number, number + 1]);
    return _commit(
      (player, campaign, config, now) =>
          player.startLevel(campaign, number, config, nowMs: now),
    );
  }

  /// Starts (or replays) a daily challenge [level] (Phase 9).
  Future<PlayerOutcome> startChallenge(LevelDefinition level) =>
      _commit((player, _, _, _) => player.startChallenge(level));

  /// Runs a gameplay [command] (rotate, undo, pause …) on the active
  /// attempt **synchronously**: the new state is published in the same
  /// frame, so rapid taps always build on each other and never race.
  /// The save follows in the background; rapid changes coalesce into one
  /// write of the latest state (D-045). Returns null when there is no
  /// attempt or a settle/start is being saved.
  ///
  /// Rotations carry no reward or deduction, so losing the last few to a
  /// crash before the write lands is safe. Settling and starting stay
  /// save-before-show ([settle], [startLevel]).
  SessionResult? play(SessionResult Function(GameSession session) command) {
    final current = state.value;
    final session = current?.player.active;
    if (current == null || session == null || _committing) return null;
    final result = command(session);
    if (result case SessionAccepted(session: final next)) {
      if (current.player.updateSession(next) case PlayerUpdated(
        state: final player,
      )) {
        state = AsyncData((
          player: player,
          loadedFrom: current.loadedFrom,
          discardedAttempt: current.discardedAttempt,
        ));
        _scheduleSave();
      }
    }
    return result;
  }

  /// Runs a player-level gameplay [change] (a rotation that may pay for a
  /// Free Turn, a booster, extra moves) synchronously, like [play]. The
  /// board change and its payment are one state and one save document,
  /// so a crash before the background write loses both together and never
  /// one without the other (D-056). Returns null when nothing is loaded,
  /// no attempt is active, or a settle or start is being saved.
  PlayerOutcome? act(
    PlayerOutcome Function(
      PlayerState player,
      Campaign campaign,
      EconomyConfig config,
      int nowMs,
    )
    change,
  ) {
    final current = state.value;
    final base = ref.read(campaignProvider).value;
    final campaign = base == null || current == null
        ? null
        : withActiveChallenge(
            base,
            current.player.active?.levelId,
            ref.read(dailyBuiltProvider),
          );
    if (current == null ||
        campaign == null ||
        current.player.active == null ||
        _committing) {
      return null;
    }
    final outcome = change(
      current.player,
      campaign,
      ref.read(economyConfigProvider),
      ref.read(clockProvider)(),
    );
    if (outcome case PlayerUpdated(state: final player)) {
      state = AsyncData((
        player: player,
        loadedFrom: current.loadedFrom,
        discardedAttempt: current.discardedAttempt,
      ));
      _scheduleSave();
    }
    return outcome;
  }

  /// Completes once every queued save and command has finished (call when
  /// the app is backgrounded).
  Future<void> flush() => _queue;

  bool _committing = false;
  bool _saveQueued = false;

  void _scheduleSave() {
    if (_saveQueued) return;
    _saveQueued = true;
    _queue = _queue.then((_) async {
      _saveQueued = false;
      final player = state.value?.player;
      if (player == null) return;
      try {
        await ref.read(saveRepositoryProvider).save(player);
      } on Exception catch (e) {
        // The state stays in memory; the next change or flush retries.
        debugPrint('Background save failed: $e');
      }
    });
  }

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

  /// Settles a finished attempt (reward, stars, or life) exactly once,
  /// with its power-event progress in the same save (Phase 10).
  Future<PlayerOutcome> settle() => _commit((player, campaign, config, now) {
    final levelId = player.active?.levelId;
    final campaignLevel = levelId != null && DailyIds.dayOf(levelId) == null;
    final outcome = player.settleWithEvents(
      campaign,
      config,
      ref.read(eventConfigProvider),
      localDayAt(now),
      nowMs: now,
    );
    // Completed campaign levels pace interstitials (Phase 11).
    if (outcome case PlayerUpdated(:final state, :final settlement)
        when settlement is SettledWin && campaignLevel) {
      return PlayerUpdated(state.countAdCompletion(), settlement);
    }
    return outcome;
  });

  /// Applies an out-of-level change (Energy Store purchase, lives refill,
  /// profile badge). Saved before the UI sees it, like [settle], so a
  /// purchase is never shown and then lost.
  Future<PlayerOutcome> command(
    PlayerOutcome Function(PlayerState, Campaign, EconomyConfig, int) change,
  ) => _commit(change);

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
    final campaign = withActiveChallenge(
      await ref.read(campaignProvider.future),
      current.player.active?.levelId,
      ref.read(dailyBuiltProvider),
    );
    final outcome = change(
      current.player,
      campaign,
      ref.read(economyConfigProvider),
      ref.read(clockProvider)(),
    );
    if (outcome case PlayerUpdated(state: final next)) {
      // Persist first: the UI never shows a state that is not saved.
      _committing = true;
      try {
        await ref.read(saveRepositoryProvider).save(next);
      } finally {
        _committing = false;
      }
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
