import 'package:snap_circuit/game/events/energy_crate.dart';

/// What an event counts. Every metric is earned only by legitimate play;
/// nothing can be bought.
enum EventMetric {
  /// Reactor charge: the stars of each win (1–3).
  reactorCharge,

  /// Levels won (campaign and daily challenge).
  levelsWon,

  /// Coins earned from level and challenge wins.
  coinsEarned,

  /// Wins with all three stars.
  perfectWins,

  /// Campaign levels cleared for the first time.
  newLevels,
}

/// One reward step of an event: reach [target] to unlock [crate].
final class EventMilestone {
  const EventMilestone(this.target, this.crate);

  final int target;
  final EnergyCrate crate;
}

/// The reusable shape of an event (one generic screen shows them all).
final class EventTemplate {
  const EventTemplate({
    required this.key,
    required this.title,
    required this.goal,
    required this.metric,
    required this.durationDays,
    required this.milestones,
    this.minUnlockedLevel = 1,
    this.needsNewLevels = false,
  });

  /// Stable id prefix (`reactor`, `circuit` …); part of saved event ids.
  final String key;
  final String title;

  /// One line on how to progress, shown on the card.
  final String goal;
  final EventMetric metric;
  final int durationDays;

  /// Ascending targets.
  final List<EventMilestone> milestones;

  /// Eligibility: the player must have reached this campaign level.
  final int minUnlockedLevel;

  /// Eligibility: only while some campaign level is still uncleared.
  final bool needsNewLevels;

  int get finalTarget => milestones.last.target;
}

/// A template scheduled on concrete local days: active from [startDay]
/// up to, not including, [endDay].
final class ScheduledEvent {
  const ScheduledEvent(this.template, this.startDay);

  final EventTemplate template;
  final int startDay;

  int get endDay => startDay + template.durationDays;

  /// Saved id: `key-startDay`, unique per occurrence.
  String get id => '${template.key}-$startDay';

  bool activeOn(int day) => day >= startDay && day < endDay;

  @override
  bool operator ==(Object other) =>
      other is ScheduledEvent &&
      other.template.key == template.key &&
      other.startDay == startDay;

  @override
  int get hashCode => Object.hash(template.key, startDay);
}
