import 'dart:math' as math;

import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/economy/wallet.dart';
import 'package:snap_circuit/game/events/event_config.dart';
import 'package:snap_circuit/game/events/event_definition.dart';
import 'package:snap_circuit/game/levels/campaign.dart';
import 'package:snap_circuit/game/progression/daily_state.dart';
import 'package:snap_circuit/game/progression/player_rewards.dart';
import 'package:snap_circuit/game/progression/player_state.dart';

/// What one win contributes to events.
typedef EventGain = ({int stars, int coins, bool newLevel});

/// One event as the player sees it on a local day.
final class EventView {
  const EventView({
    required this.event,
    required this.value,
    required this.claimed,
    required this.today,
  });

  final ScheduledEvent event;

  /// Metric so far, capped at the final milestone.
  final int value;
  final Set<int> claimed;
  final int today;

  EventTemplate get template => event.template;

  bool get ended => today >= event.endDay;

  /// Whole local days left, counting today (0 once ended).
  int get daysLeft => math.max(0, event.endDay - today);

  bool reached(int index) => value >= template.milestones[index].target;

  /// Milestones reached and not yet opened.
  List<int> get claimable => [
    for (var i = 0; i < template.milestones.length; i++)
      if (reached(i) && !claimed.contains(i)) i,
  ];

  bool get complete => claimed.length == template.milestones.length;
}

/// Power events and Energy Crates (Phase 10, D-063). Days are local day
/// numbers from the app, so rules stay pure. Every crate payment has a
/// transaction id `event:<id>:<milestone>`, and the claim is recorded in
/// the same state, so a crate opens exactly once.
extension PlayerEvents on PlayerState {
  bool _eligible(EventTemplate t, int levels) =>
      progress.unlockedLevel >= t.minUnlockedLevel &&
      (!t.needsNewLevels || progress.bestStars.length < levels);

  /// Active eligible events on [today], plus ended ones whose crates can
  /// still be opened (grace period). The reactor comes first.
  List<EventView> eventViews(
    EventConfig config,
    int today, {
    required int levels,
  }) {
    final views = <EventView>[];
    final ids = <String>{};
    for (final e in config.scheduledOn(today)) {
      if (!_eligible(e.template, levels)) continue;
      views.add(_view(e, today));
      ids.add(e.id);
    }
    for (final id in events.progress.keys) {
      final e = config.byId(id);
      if (e == null || ids.contains(id)) continue;
      if (today < e.endDay || today >= e.endDay + config.graceDays) continue;
      final view = _view(e, today);
      if (view.claimable.isNotEmpty) views.add(view);
    }
    return views;
  }

  EventView _view(ScheduledEvent e, int today) {
    final p = events.of(e.id);
    return EventView(
      event: e,
      value: p.value,
      claimed: p.claimed,
      today: today,
    );
  }

  /// Adds a win's contribution to every active eligible event on [today].
  PlayerState recordEventWin(
    EventConfig config,
    int today,
    EventGain gain, {
    required int levels,
  }) {
    var next = events;
    for (final e in config.scheduledOn(today)) {
      final t = e.template;
      if (!_eligible(t, levels)) continue;
      final add = switch (t.metric) {
        EventMetric.reactorCharge => gain.stars,
        EventMetric.levelsWon => 1,
        EventMetric.coinsEarned => gain.coins,
        EventMetric.perfectWins => gain.stars >= 3 ? 1 : 0,
        EventMetric.newLevels => gain.newLevel ? 1 : 0,
      };
      if (add <= 0) continue;
      final p = next.of(e.id);
      final value = math.min(t.finalTarget, p.value + add);
      if (value != p.value) next = next.put(e.id, p.copyWith(value: value));
    }
    return copyWith(events: next);
  }

  /// Opens the crate of milestone [index] of event [id]: allowed while the
  /// event runs and for [EventConfig.graceDays] after it ends.
  PlayerOutcome openCrate(
    EventConfig config,
    EconomyConfig economy,
    String id,
    int index,
    int today, {
    required int nowMs,
  }) {
    final e = config.byId(id);
    if (e == null ||
        today < e.startDay ||
        today >= e.endDay + config.graceDays ||
        index < 0 ||
        index >= e.template.milestones.length) {
      return const PlayerRejected(PlayerRejection.eventUnavailable);
    }
    final p = events.of(id);
    if (p.claimed.contains(index)) {
      return const PlayerRejected(PlayerRejection.crateOpened);
    }
    if (p.value < e.template.milestones[index].target) {
      return const PlayerRejected(PlayerRejection.eventUnavailable);
    }
    return PlayerUpdated(_payCrate(economy, e, index, nowMs));
  }

  PlayerState _payCrate(
    EconomyConfig economy,
    ScheduledEvent e,
    int index,
    int nowMs,
  ) {
    final crate = e.template.milestones[index].crate;
    var next = this;
    for (var i = 0; i < crate.contents.length; i++) {
      next = next.grant(
        crate.contents[i],
        'event:${e.id}:$index:$i',
        CoinReason.eventReward,
        economy,
        nowMs,
      );
    }
    final p = next.events.of(e.id);
    return next.copyWith(
      events: next.events.put(
        e.id,
        p.copyWith(claimed: Set.unmodifiable({...p.claimed, index})),
      ),
    );
  }

  /// Settles the finished attempt ([PlayerState.settle]) and, on a win,
  /// adds it to the running events in the **same** state, so the win and
  /// its event progress are saved together. Ended events are tidied up
  /// ([settleExpiredEvents]) at the same time.
  PlayerOutcome settleWithEvents(
    Campaign campaign,
    EconomyConfig economy,
    EventConfig config,
    int today, {
    required int nowMs,
  }) {
    final levelId = active?.levelId;
    final outcome = settle(campaign, economy, nowMs: nowMs, day: today);
    if (outcome is! PlayerUpdated) return outcome;
    final levels = campaign.length;
    var next = outcome.state.settleExpiredEvents(
      config,
      economy,
      today,
      nowMs: nowMs,
    );
    if (outcome.settlement case SettledWin(
      :final stars,
      :final coins,
      :final previousBest,
      :final rewardedBefore,
    )) {
      final challenge = levelId != null && DailyIds.dayOf(levelId) != null;
      next = next.recordEventWin(config, today, (
        stars: stars,
        coins: coins,
        // A level cleared before a campaign reset is not new (D-098).
        newLevel: !challenge && previousBest == 0 && rewardedBefore == 0,
      ), levels: levels);
    }
    return PlayerUpdated(next, outcome.settlement);
  }

  /// Ids of saved events past their grace period (see
  /// [settleExpiredEvents]).
  bool hasExpiredEvents(EventConfig config, int today) =>
      events.progress.keys.any((id) {
        final e = config.byId(id);
        return e == null || today >= e.endDay + config.graceDays;
      });

  /// Safe expiration: events past their grace period have any reached,
  /// unopened crates delivered automatically, then their progress is
  /// dropped (and so are ids no config knows). Returns this state when
  /// nothing changed.
  PlayerState settleExpiredEvents(
    EventConfig config,
    EconomyConfig economy,
    int today, {
    required int nowMs,
  }) {
    var next = this;
    final drop = <String>[];
    for (final id in events.progress.keys) {
      final e = config.byId(id);
      if (e == null) {
        drop.add(id);
        continue;
      }
      if (today < e.endDay + config.graceDays) continue;
      for (final i in _view(e, today).claimable) {
        next = next._payCrate(economy, e, i, nowMs);
      }
      drop.add(id);
    }
    if (drop.isEmpty) return this;
    return next.copyWith(events: next.events.without(drop));
  }
}
