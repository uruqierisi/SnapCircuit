import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/analytics/analytics_event.dart';
import 'package:snap_circuit/game/analytics/analytics_tracker.dart';
import 'package:snap_circuit/game/economy/lives_state.dart';
import 'package:snap_circuit/game/economy/wallet.dart';
import 'package:snap_circuit/game/progression/daily_state.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/progress_state.dart';
import 'package:snap_circuit/game/purchases/purchase_ledger.dart';
import 'package:snap_circuit/game/state/game_session.dart';
import 'package:snap_circuit/services/analytics/analytics_sink.dart';

import '../levels/level_fixtures.dart';
import '../progression/player_fixtures.dart';

void main() {
  final level = sampleLevel(1);

  GameSession session(String attempt, {String id = 'c001'}) =>
      GameSession.start(
        levelId: id,
        attemptId: attempt,
        puzzle: level.puzzle,
        moveBudget: level.moveBudget,
        stars: level.stars,
      );

  PlayerState player({GameSession? active, DailyState? daily}) => PlayerState(
    progress: ProgressState.initial(),
    wallet: Wallet(balance: 100),
    lives: const LivesState.full(5),
    active: active,
    daily: daily ?? DailyState.empty,
  );

  List<String> names(List<AnalyticsEvent> events) => [
    for (final e in events) e.name,
  ];

  test('events accept only safe tokens: no free text or identifiers', () {
    expect(
      AnalyticsEvent('level_start', {'level': 'c001'}).name,
      'level_start',
    );
    for (final bad in <Object>['Alice Smith', 'a@b.com', 'x' * 41, 1.5]) {
      expect(
        () => AnalyticsEvent('reward_claim', {'kind': bad}),
        throwsArgumentError,
        reason: '$bad',
      );
    }
    expect(() => AnalyticsEvent('Level Start'), throwsArgumentError);
  });

  test('a start, a win and a retry after a failure are told apart', () {
    final tracker = AnalyticsTracker();
    final idle = player();
    final started = player(active: session('a1'));
    expect(names(tracker.observe(idle, started)), ['level_start']);
    expect(tracker.observe(idle, started).single.params['retry'], isFalse);

    final won = player(active: playWitness(session('a1'), level));
    final done = tracker.observe(won, idle).single;
    expect(done.name, 'level_complete');
    expect(done.params['level'], 'c001');
    expect(done.params['stars'], greaterThan(0));

    final lost = player(active: accepted(session('a2').leave()));
    expect(names(tracker.observe(lost, idle)), ['level_quit']);
    final again = tracker.observe(idle, player(active: session('a3')));
    expect(again.single.params['retry'], isTrue);
  });

  test('daily challenge attempts are anonymised to "daily"', () {
    final tracker = AnalyticsTracker();
    final events = tracker.observe(
      player(),
      player(active: session('d1', id: DailyIds.of(20440))),
    );
    expect(events.single.params['level'], 'daily');
  });

  test('rewards and purchases are derived from the saved state', () {
    final tracker = AnalyticsTracker();
    final before = player();
    final after = before.copyWith(
      daily: before.daily.copyWith(claims: 1),
      purchases: PurchaseLedger(
        transactions: const ['GPA.1'],
        entitlements: const ['remove_ads'],
      ),
    );
    expect(names(tracker.observe(before, after)), [
      'reward_claim',
      'purchase_delivered',
    ]);
    expect(tracker.observe(after, after), isEmpty);
    expect(tracker.observe(null, after), isEmpty);
  });

  test('local diagnostics keep a bounded window and per-name counts', () {
    var t = 0;
    final sink = LocalDiagnostics(now: () => t++, capacity: 3);
    for (var i = 0; i < 5; i++) {
      sink.record(AnalyticsEvent('level_start', {'n': i}));
    }
    sink.record(AnalyticsEvent('app_launch'));
    expect(sink.recent, hasLength(3));
    expect(sink.recent.first.event.params['n'], 3);
    expect(sink.recent.last.event.name, 'app_launch');
    expect(sink.counts, {'level_start': 5, 'app_launch': 1});
  });
}
