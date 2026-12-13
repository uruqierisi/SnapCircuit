import 'package:snap_circuit/game/analytics/analytics_event.dart';
import 'package:snap_circuit/game/progression/daily_state.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/state/game_session.dart';
import 'package:snap_circuit/game/state/session_phase.dart';

/// Derives gameplay measurements from saved-state transitions (Phase 13,
/// D-069), so no gameplay code carries tracking calls and every event
/// reflects something that really happened to the save. It remembers
/// only the last failed level, to tell a retry from a new start.
final class AnalyticsTracker {
  String? _lastFailed;

  List<AnalyticsEvent> observe(PlayerState? before, PlayerState after) {
    if (before == null || identical(before, after)) return const [];
    return [
      ..._ended(before.active, after.active),
      ..._started(before.active, after.active),
      ..._boosters(before.active, after.active),
      ..._rewards(before, after),
    ];
  }

  static String _level(String id) => DailyIds.dayOf(id) == null ? id : 'daily';

  Iterable<AnalyticsEvent> _ended(GameSession? was, GameSession? now) sync* {
    if (was == null || now?.attemptId == was.attemptId) return;
    final level = _level(was.levelId);
    final moves = {'level': level, 'moves_used': was.movesUsed};
    switch (was.phase) {
      case Won(:final stars):
        _lastFailed = null;
        yield AnalyticsEvent('level_complete', {
          ...moves,
          'stars': stars,
          'move_budget': was.moveBudget,
          'boosters_used': was.boostersUsed,
        });
      case OutOfMoves() || Failed():
        _lastFailed = was.levelId;
        yield AnalyticsEvent('level_fail', moves);
      case Abandoned() || Playing() || Paused():
        _lastFailed = was.levelId;
        yield AnalyticsEvent('level_quit', moves);
    }
  }

  Iterable<AnalyticsEvent> _started(GameSession? was, GameSession? now) sync* {
    if (now == null || now.attemptId == was?.attemptId) return;
    yield AnalyticsEvent('level_start', {
      'level': _level(now.levelId),
      'move_budget': now.moveBudget,
      'retry': now.levelId == _lastFailed,
    });
  }

  Iterable<AnalyticsEvent> _boosters(GameSession? was, GameSession? now) sync* {
    if (was == null || now == null || now.attemptId != was.attemptId) return;
    final used = now.boostersUsed - was.boostersUsed;
    if (used > 0) {
      yield AnalyticsEvent('booster_used', {
        'level': _level(now.levelId),
        'count': used,
      });
    }
  }

  Iterable<AnalyticsEvent> _rewards(PlayerState a, PlayerState b) sync* {
    if (b.daily.claims > a.daily.claims) {
      yield AnalyticsEvent('reward_claim', {'kind': 'daily'});
    }
    if (b.daily.challengeWins > a.daily.challengeWins) {
      yield AnalyticsEvent('daily_challenge_complete');
    }
    for (final MapEntry(key: id, value: progress)
        in b.events.progress.entries) {
      final opened =
          progress.claimed.length -
          (a.events.progress[id]?.claimed.length ?? 0);
      if (opened > 0) {
        yield AnalyticsEvent('event_crate_open', {
          'event': id.split('-').first,
          'count': opened,
        });
      }
    }
    final bought =
        b.purchases.transactions.length - a.purchases.transactions.length;
    if (bought > 0) {
      yield AnalyticsEvent('purchase_delivered', {'count': bought});
    }
    final restored =
        b.purchases.entitlements.length - a.purchases.entitlements.length;
    if (restored > 0 && bought == 0) {
      yield AnalyticsEvent('purchase_restored', {'count': restored});
    }
  }
}
