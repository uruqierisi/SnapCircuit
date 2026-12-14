import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/economy/journey_rewards.dart';
import 'package:snap_circuit/game/economy/wallet.dart';
import 'package:snap_circuit/game/levels/campaign_structure.dart';
import 'package:snap_circuit/game/progression/player_rewards.dart';
import 'package:snap_circuit/game/progression/player_state.dart';

/// Where one Journey Rewards node stands for the player.
enum JourneyNodeState {
  /// Not reached yet.
  locked,

  /// Reached and waiting to be claimed.
  claimable,

  /// Claimed.
  claimed,

  /// Reached before the save upgraded to Journey Rewards: shown as
  /// reached, pays nothing (no retroactive rewards).
  legacy,
}

/// Journey Rewards rules (Phase 17, D-072). A node is reached when its
/// level is completed (it has saved stars) and pays its contents once,
/// under transaction ids `journey:<level>:<i>`. The claim and the payment
/// are one state change, so a retried or doubled claim pays once.
extension PlayerJourney on PlayerState {
  bool _completed(int level) =>
      progress.bestStars.containsKey(CampaignStructure.levelId(level));

  JourneyNodeState journeyNode(int level, JourneyRewards track) {
    if (!track.isNode(level) || !_completed(level)) {
      return JourneyNodeState.locked;
    }
    final journey = rewards.journey;
    if (journey.isLegacy(level)) return JourneyNodeState.legacy;
    if (journey.isSettled(level)) return JourneyNodeState.claimed;
    return JourneyNodeState.claimable;
  }

  /// Claimable nodes, oldest first. Only nodes after the settled prefix
  /// are scanned, up to the furthest completed level, so this stays cheap
  /// over a 10,000-level campaign.
  List<int> claimableJourney(JourneyRewards track) {
    final from = track.nodeFrom(rewards.journey.through + 1);
    final to = progress.unlockedLevel;
    return [
      for (var l = from; l <= to; l += track.interval)
        if (journeyNode(l, track) == JourneyNodeState.claimable) l,
    ];
  }

  /// Claims node [level].
  PlayerOutcome claimJourney(
    int level,
    JourneyRewards track,
    EconomyConfig config, {
    required int nowMs,
  }) {
    final node = track.at(level);
    switch (journeyNode(level, track)) {
      case JourneyNodeState.locked:
        return const PlayerRejected(PlayerRejection.journeyLocked);
      case JourneyNodeState.claimed || JourneyNodeState.legacy:
        return const PlayerRejected(PlayerRejection.journeyClaimed);
      case JourneyNodeState.claimable:
        break;
    }
    if (node == null) {
      return const PlayerRejected(PlayerRejection.journeyLocked);
    }
    var next = this;
    for (final (i, reward) in node.contents.indexed) {
      next = next.grant(
        reward,
        'journey:$level:$i',
        CoinReason.journeyReward,
        config,
        nowMs,
      );
    }
    return PlayerUpdated(
      next.copyWith(
        rewards: next.rewards.copyWith(
          journey: next.rewards.journey.claim(level, interval: track.interval),
        ),
      ),
    );
  }

  /// Claims every node in [levels] as one state change (CLAIM ALL), so one
  /// save covers them all. Nodes that are not claimable are skipped; if
  /// none could be claimed, the first rejection is returned. Each node
  /// keeps its own transaction ids, so this pays exactly what claiming
  /// them one by one would.
  PlayerOutcome claimJourneyAll(
    Iterable<int> levels,
    JourneyRewards track,
    EconomyConfig config, {
    required int nowMs,
  }) {
    var next = this;
    PlayerRejected? first;
    var paid = 0;
    for (final level in levels) {
      switch (next.claimJourney(level, track, config, nowMs: nowMs)) {
        case PlayerUpdated(:final state):
          next = state;
          paid++;
        case final PlayerRejected rejected:
          first ??= rejected;
      }
    }
    if (paid == 0) {
      return first ?? const PlayerRejected(PlayerRejection.journeyLocked);
    }
    return PlayerUpdated(next);
  }
}
