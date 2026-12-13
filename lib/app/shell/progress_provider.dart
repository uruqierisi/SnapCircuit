import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:snap_circuit/features/gameplay/player_controller.dart';
import 'package:snap_circuit/game/levels/campaign_structure.dart';
import 'package:snap_circuit/game/progression/daily_state.dart';
import 'package:snap_circuit/game/progression/progress_view.dart';
import 'package:snap_circuit/services/content/campaign_loader.dart';

/// The read-only campaign progress every menu screen shows; null until
/// the save and the campaign are loaded.
final progressViewProvider = Provider<ProgressView?>((ref) {
  // Only progress matters: rotations and other gameplay changes keep the
  // same ProgressState, so the 10,000-level view is not rebuilt per move.
  final progress = ref.watch(
    playerControllerProvider.select((s) => s.value?.player.progress),
  );
  final length = ref.watch(campaignProvider.select((c) => c.value?.length));
  if (progress == null || length == null) return null;
  return ProgressView.of(progress, ref.read(campaignProvider).requireValue);
});

/// The level of the saved, unfinished attempt, if any: its campaign
/// number, or 0 for a daily challenge (Phase 9).
final attemptLevelProvider = Provider<int?>((ref) {
  final player = ref.watch(playerControllerProvider).value?.player;
  final campaign = ref.watch(campaignProvider).value;
  final active = player?.active;
  if (active == null || campaign == null) return null;
  if (DailyIds.dayOf(active.levelId) != null) return 0;
  // From the id: the level's segment need not be in memory.
  return CampaignStructure.numberOf(active.levelId);
});

/// The level PLAY opens: the saved attempt if there is one, otherwise the
/// furthest unlocked level.
final playLevelProvider = Provider<int?>((ref) {
  final attempt = ref.watch(attemptLevelProvider);
  if (attempt != null && attempt > 0) return attempt;
  final player = ref.watch(playerControllerProvider).value?.player;
  final campaign = ref.watch(campaignProvider).value;
  if (player == null || campaign == null) return null;
  return player.progress.unlockedLevel.clamp(1, campaign.length);
});
