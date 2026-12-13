import 'package:snap_circuit/game/events/event_config.dart';
import 'package:snap_circuit/game/events/events_state.dart';
import 'package:snap_circuit/game/levels/campaign.dart';
import 'package:snap_circuit/game/milestones/milestones.dart';
import 'package:snap_circuit/game/progression/progress_state.dart';
import 'package:snap_circuit/game/save/save_format_exception.dart';

/// Presented celebrations; null (a migrated save) marks everything the
/// save already reached as presented, so updates never replay unlocks.
Set<String> decodeCelebrated(
  Object? json,
  ProgressState progress,
  Campaign campaign,
  EventsState events,
) => switch (json) {
  null => {
    for (final m in Milestones.achieved(
      progress,
      campaign,
      events,
      EventConfig.standard,
    ))
      m.key,
  },
  final List<Object?> keys when keys.every((k) => k is String) =>
    keys.cast<String>().toSet(),
  _ => throw const SaveFormatException(
    'save.celebrated',
    'expected a list of milestone keys',
  ),
};
