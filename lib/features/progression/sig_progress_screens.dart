import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snap_circuit/app/shell/progress_provider.dart';
import 'package:snap_circuit/app/shell/sig_navigation.dart';
import 'package:snap_circuit/features/gameplay/player_controller.dart';
import 'package:snap_circuit/features/progression/sig_collection.dart';
import 'package:snap_circuit/features/progression/sig_level_sheet.dart';
import 'package:snap_circuit/features/progression/sig_map.dart';
import 'package:snap_circuit/features/settings/feedback_provider.dart';
import 'package:snap_circuit/features/settings/preferences_controller.dart';
import 'package:snap_circuit/game/board/sig_device_art.dart';
import 'package:snap_circuit/game/progression/player_album.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/player_store.dart';
import 'package:snap_circuit/services/audio/sig_feedback.dart';
import 'package:snap_circuit/services/content/campaign_loader.dart';

/// The Levels destination: the map bound to the real progress. An
/// unlocked level opens its preview sheet; a locked one says how to
/// unlock it and never opens.
class SigMapScreen extends ConsumerWidget {
  const SigMapScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(progressViewProvider);
    final p = SigNavigation.paletteOf(context);
    final still =
        ref.watch(preferencesControllerProvider).reducedMotion ||
        MediaQuery.disableAnimationsOf(context);
    return ColoredBox(
      color: p.backgroundTop,
      child: progress == null
          ? const SizedBox.shrink()
          : SigLevelMap(
              palette: p,
              progress: progress,
              still: still,
              onLevel: (n) => unawaited(preview(context, ref, n)),
              onLocked: (n) => _locked(context, ref, n, progress.current),
            ),
    );
  }

  static void _locked(BuildContext context, WidgetRef ref, int n, int now) {
    ref.read(feedbackProvider).play(SigSound.invalid);
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Level $n is locked. Complete level $now to go on.'),
        ),
      );
  }

  /// Opens the preview of unlocked [level]; its action starts play.
  static Future<void> preview(
    BuildContext context,
    WidgetRef ref,
    int n,
  ) async {
    final progress = ref.read(progressViewProvider);
    if (progress == null || !progress.isUnlocked(n)) return;
    // Levels past the first 100 live in segments loaded on demand.
    final campaign = await ref.read(campaignProvider.notifier).ensure([n]);
    final def = campaign.byNumber(n);
    if (def == null || !context.mounted) return;
    ref.read(feedbackProvider).play(SigSound.ui);
    final p = SigNavigation.paletteOf(context);
    final board = def.puzzle.board;
    final facts = (
      level: n,
      bestStars: progress.starsOf(n),
      moveBudget: def.moveBudget,
      threeStarMoves: def.stars.three,
      rows: board.rows,
      cols: board.cols,
      attempt: ref.read(attemptLevelProvider),
    );
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: p.scrim,
      builder: (sheet) => SigLevelSheet(
        palette: p,
        facts: facts,
        onPlay: () {
          Navigator.of(sheet).pop();
          unawaited(SigNavigation.play(context, ref, n));
        },
      ),
    );
  }
}

/// The Devices destination: the collection bound to the real progress.
class SigCollectionScreen extends ConsumerWidget {
  const SigCollectionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(progressViewProvider);
    final player = ref.watch(playerControllerProvider).value?.player;
    final p = SigNavigation.paletteOf(context);
    return ColoredBox(
      color: p.backgroundTop,
      child: progress == null
          ? const SizedBox.shrink()
          : SigCollection(
              palette: p,
              progress: progress,
              isNew: {
                if (player != null)
                  for (final d in DeviceModel.collectable)
                    if (player.isNewDevice(d, progress)) d,
              },
              onOpen: (device) {
                if (SigSound.voiceOf(device) case final voice?) {
                  ref.read(feedbackProvider).play(voice);
                }
                unawaited(
                  ref
                      .read(playerControllerProvider.notifier)
                      .command(
                        (player, _, _, _) =>
                            PlayerUpdated(player.markDeviceSeen(device)),
                      ),
                );
              },
              badge: ref
                  .watch(playerControllerProvider)
                  .value
                  ?.player
                  .profile
                  .badge,
              onBadge: (device) {
                ref.read(feedbackProvider).play(SigSound.ui);
                unawaited(
                  ref
                      .read(playerControllerProvider.notifier)
                      .command(
                        (player, campaign, _, _) =>
                            player.setBadge(device, campaign),
                      ),
                );
              },
            ),
    );
  }
}
