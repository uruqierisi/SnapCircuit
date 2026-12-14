import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snap_circuit/features/gameplay/player_controller.dart';
import 'package:snap_circuit/game/daily/daily_challenge.dart';
import 'package:snap_circuit/game/levels/campaign.dart';
import 'package:snap_circuit/game/progression/daily_state.dart';
import 'package:snap_circuit/services/content/campaign_loader.dart';

/// The player's local calendar day at UTC epoch [ms] (dailies follow the
/// device's own date, GDD §14).
int localDayAt(int ms) {
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
  return LocalDay.of(d.year, d.month, d.day);
}

/// UTC epoch ms of the local midnight that starts local [day].
int startOfLocalDay(int day) {
  final d = DateTime.fromMillisecondsSinceEpoch(day * 86400000, isUtc: true);
  return DateTime(d.year, d.month, d.day).millisecondsSinceEpoch;
}

/// Builds a day's challenge. Off the UI thread by default (generation and
/// solving take a moment on a phone); tests substitute a direct call.
final dailyBuilderProvider =
    Provider<Future<DailyPuzzle> Function(int day, Campaign campaign)>(
      (ref) =>
          (day, campaign) => compute(_build, (day, campaign)),
    );

DailyPuzzle _build((int, Campaign) args) =>
    DailyChallenge.build(args.$1, args.$2);

/// Challenges built this session, by day (deterministic, so never stale).
final dailyBuiltProvider = Provider<Map<int, DailyPuzzle>>((ref) => {});

/// [campaign] plus the daily challenge [activeId] plays, if it is one, so
/// the engine, boosters and settling find it by id like any level. A
/// challenge not built yet this session (a saved attempt) is built here,
/// once; it is deterministic.
Campaign withActiveChallenge(
  Campaign campaign,
  String? activeId,
  Map<int, DailyPuzzle> built,
) {
  final day = activeId == null ? null : DailyIds.dayOf(activeId);
  if (day == null) return campaign;
  final puzzle = built[day] ??= DailyChallenge.build(day, campaign);
  return campaign.withExtra(puzzle.level);
}

/// The challenge for local [day] (Phase 9, D-061).
final dailyPuzzleProvider = FutureProvider.family<DailyPuzzle, int>((
  ref,
  day,
) async {
  final built = ref.read(dailyBuiltProvider);
  final known = built[day];
  if (known != null) return known;
  final campaign = await ref.watch(campaignProvider.future);
  final puzzle = await ref.read(dailyBuilderProvider)(day, campaign);
  built[day] = puzzle;
  return puzzle;
});

/// The campaign plus the daily challenge being played, for widgets.
/// (The player controller builds the same with [withActiveChallenge].)
/// Null until the campaign is loaded.
final playCampaignProvider = Provider<Campaign?>((ref) {
  final campaign = ref.watch(campaignProvider).value;
  if (campaign == null) return null;
  final activeId = ref.watch(
    playerControllerProvider.select((s) => s.value?.player.active?.levelId),
  );
  return withActiveChallenge(campaign, activeId, ref.read(dailyBuiltProvider));
});
