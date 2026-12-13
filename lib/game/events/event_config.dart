import 'package:snap_circuit/game/boosters/booster_type.dart';
import 'package:snap_circuit/game/economy/daily_reward.dart';
import 'package:snap_circuit/game/events/energy_crate.dart';
import 'package:snap_circuit/game/events/event_definition.dart';

/// The local event calendar and all event balancing (Phase 10, D-063).
/// Provisional defaults, versioned like [EconomyConfig]. The schedule is
/// pure arithmetic on local day numbers, so every device shows the same
/// events on the same date with no network.
///
/// - The **Power Reactor** runs every week, Monday to Sunday.
/// - One **challenge** runs at a time, in 3-day blocks, rotating through
///   [challenges].
final class EventConfig {
  const EventConfig({
    required this.version,
    required this.reactor,
    required this.challenges,
    required this.challengeAnchorDay,
    required this.graceDays,
  });

  /// Bump when templates change meaning; saved progress keys stay valid
  /// because ids carry the template key and start day.
  final int version;
  final EventTemplate reactor;
  final List<EventTemplate> challenges;

  /// Day number that starts challenge block 0 (a Monday).
  final int challengeAnchorDay;

  /// Days after an event ends during which its unclaimed crates can still
  /// be opened; after that they are delivered automatically.
  final int graceDays;

  /// Events scheduled on [day] (before eligibility).
  List<ScheduledEvent> scheduledOn(int day) {
    final weekday = (day + 3) % 7; // 0 = Monday (1970-01-01 a Thursday)
    final length = challenges.first.durationDays;
    // Floor division: days before the anchor fall in negative blocks.
    final block = ((day - challengeAnchorDay) / length).floor();
    final blockStart = challengeAnchorDay + block * length;
    final rotation = block % challenges.length; // Dart: never negative
    return [
      ScheduledEvent(reactor, day - weekday),
      ScheduledEvent(challenges[rotation], blockStart),
    ];
  }

  /// The occurrence a saved id names, or null if it names none.
  ScheduledEvent? byId(String id) {
    final m = _id.firstMatch(id);
    if (m == null) return null;
    final start = int.parse(m.group(2)!);
    for (final t in [reactor, ...challenges]) {
      if (t.key == m.group(1)) return ScheduledEvent(t, start);
    }
    return null;
  }

  /// `key-startDay`; the day may be negative (before 1970, in tests).
  static final RegExp _id = RegExp(r'^([a-z]+)-(-?\d+)$');

  static const EnergyCrate _spark = EnergyCrate(CrateTier.spark, [
    DailyCoins(30),
  ]);

  static const EventConfig standard = EventConfig(
    version: 1,
    challengeAnchorDay: 20444, // Monday 2025-12-22
    graceDays: 2,
    reactor: EventTemplate(
      key: 'reactor',
      title: 'POWER REACTOR',
      goal: 'Every star you win charges the reactor.',
      metric: EventMetric.reactorCharge,
      durationDays: 7,
      minUnlockedLevel: 2,
      milestones: [
        EventMilestone(8, EnergyCrate(CrateTier.spark, [DailyCoins(40)])),
        EventMilestone(
          20,
          EnergyCrate(CrateTier.charge, [
            DailyCoins(40),
            DailyBooster(BoosterType.hint),
          ]),
        ),
        EventMilestone(
          36,
          EnergyCrate(CrateTier.charge, [
            DailyBooster(BoosterType.freeTurn),
            DailyBooster(BoosterType.undo),
          ]),
        ),
        EventMilestone(
          56,
          EnergyCrate(CrateTier.surge, [
            DailyCoins(120),
            DailyBooster(BoosterType.hammer),
          ]),
        ),
      ],
    ),
    challenges: [
      EventTemplate(
        key: 'circuit',
        title: 'CIRCUIT COMPLETION',
        goal: 'Complete circuits: win levels.',
        metric: EventMetric.levelsWon,
        durationDays: 3,
        minUnlockedLevel: 3,
        milestones: [
          EventMilestone(4, _spark),
          EventMilestone(
            10,
            EnergyCrate(CrateTier.charge, [
              DailyCoins(40),
              DailyBooster(BoosterType.shuffle),
            ]),
          ),
        ],
      ),
      EventTemplate(
        key: 'energy',
        title: 'ENERGY COLLECTION',
        goal: 'Collect coins from your wins.',
        metric: EventMetric.coinsEarned,
        durationDays: 3,
        minUnlockedLevel: 3,
        milestones: [
          EventMilestone(80, _spark),
          EventMilestone(
            200,
            EnergyCrate(CrateTier.charge, [
              DailyCoins(40),
              DailyBooster(BoosterType.hint),
            ]),
          ),
        ],
      ),
      EventTemplate(
        key: 'perfect',
        title: 'PERFECT CIRCUIT',
        goal: 'Win levels with all three stars.',
        metric: EventMetric.perfectWins,
        durationDays: 3,
        minUnlockedLevel: 3,
        milestones: [
          EventMilestone(2, _spark),
          EventMilestone(
            6,
            EnergyCrate(CrateTier.charge, [
              DailyCoins(40),
              DailyBooster(BoosterType.freeTurn),
            ]),
          ),
        ],
      ),
      EventTemplate(
        key: 'sector',
        title: 'SECTOR MILESTONE',
        goal: 'Clear levels you have never cleared.',
        metric: EventMetric.newLevels,
        durationDays: 3,
        minUnlockedLevel: 3,
        needsNewLevels: true,
        milestones: [
          EventMilestone(2, _spark),
          EventMilestone(
            5,
            EnergyCrate(CrateTier.charge, [
              DailyCoins(40),
              DailyBooster(BoosterType.hammer),
            ]),
          ),
        ],
      ),
    ],
  );
}
