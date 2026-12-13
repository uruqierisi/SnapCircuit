import 'package:snap_circuit/game/events/event_config.dart';
import 'package:snap_circuit/game/levels/campaign.dart';
import 'package:snap_circuit/game/milestones/milestone.dart';
import 'package:snap_circuit/game/milestones/milestones.dart';
import 'package:snap_circuit/game/progression/player_state.dart';

/// Celebration bookkeeping (Phase 11.5, D-065). What to celebrate is
/// always derived from persisted progress; what was already shown is the
/// saved [PlayerState.celebrated] set, so each milestone is presented
/// exactly once, survives restarts, and never returns on replays.
extension PlayerCelebrations on PlayerState {
  /// Milestones reached but not presented yet, in presentation order.
  List<Milestone> pendingCelebrations(
    Campaign campaign,
    EventConfig eventConfig,
  ) => [
    for (final m in Milestones.achieved(
      progress,
      campaign,
      events,
      eventConfig,
    ))
      if (!celebrated.contains(m.key)) m,
  ];

  /// Records [milestones] as presented. Event keys of events no longer
  /// saved are dropped, so the set stays small.
  PlayerState markCelebrated(Iterable<Milestone> milestones) => copyWith(
    celebrated: {
      for (final k in celebrated)
        if (!k.startsWith('event:') ||
            events.progress.containsKey(k.substring(6)))
          k,
      for (final m in milestones) m.key,
    },
  );
}
