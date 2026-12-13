import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/events/event_config.dart';
import 'package:snap_circuit/game/events/events_state.dart';
import 'package:snap_circuit/game/progression/daily_state.dart';
import 'package:snap_circuit/game/progression/player_events.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/progress_state.dart';

import '../progression/player_fixtures.dart';

void main() {
  const economy = EconomyConfig.standard;
  const events = EventConfig.standard;
  final campaign = smallCampaign();
  final monday = LocalDay.of(2026, 12, 14);
  final reactor = events.scheduledOn(monday).first.id;

  PlayerState updated(PlayerOutcome o) => (o as PlayerUpdated).state;

  PlayerState playing() {
    final p = PlayerState.initial(
      economy,
      nowMs: 0,
    ).copyWith(progress: ProgressState(unlockedLevel: 2));
    return updated(p.startLevel(campaign, 1, economy, nowMs: 0));
  }

  test('a win adds its stars to the reactor in the same state', () {
    final p = playing();
    final won = playWitness(p.active!, campaign.levels[0]);
    final finished = updated(p.updateSession(won));
    final outcome = finished.settleWithEvents(
      campaign,
      economy,
      events,
      monday,
      nowMs: 10,
    );
    final settled = updated(outcome);
    expect((outcome as PlayerUpdated).settlement, isA<SettledWin>());
    expect(settled.active, isNull);
    final stars = settled.progress.starsFor(campaign.levels[0].id);
    expect(settled.events.of(reactor).value, stars);
    expect(
      settled.settleWithEvents(campaign, economy, events, monday, nowMs: 11),
      isA<PlayerRejected>(),
      reason: 'the attempt is settled once, so the gain is counted once',
    );
  });

  test('a failure or abandon adds nothing', () {
    final p = playing();
    final left = updated(
      p.updateSession(accepted(waste(p.active!, 1).leave())),
    );
    final settled = updated(
      left.settleWithEvents(campaign, economy, events, monday, nowMs: 10),
    );
    expect(settled.events, EventsState.empty);
  });

  test('settling also delivers crates of long-ended events', () {
    final old = events.scheduledOn(monday - 14).first.id;
    final p = playing().copyWith(
      events: EventsState({old: const EventProgress(value: 8)}),
    );
    final left = updated(p.updateSession(accepted(p.active!.leave())));
    final settled = updated(
      left.settleWithEvents(campaign, economy, events, monday, nowMs: 10),
    );
    expect(settled.events.progress.containsKey(old), isFalse);
    expect(settled.wallet.balance, p.wallet.balance + 40);
    expect(p.hasExpiredEvents(events, monday), isTrue);
    expect(settled.hasExpiredEvents(events, monday), isFalse);
  });
}
