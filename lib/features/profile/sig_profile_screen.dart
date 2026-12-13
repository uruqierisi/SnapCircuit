import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snap_circuit/app/shell/progress_provider.dart';
import 'package:snap_circuit/app/shell/sig_navigation.dart';
import 'package:snap_circuit/features/gameplay/player_controller.dart';
import 'package:snap_circuit/features/profile/sig_profile.dart';
import 'package:snap_circuit/features/settings/feedback_provider.dart';
import 'package:snap_circuit/game/progression/player_store.dart';
import 'package:snap_circuit/services/audio/sig_feedback.dart';

/// The Profile route bound to the real save.
class SigProfileScreen extends ConsumerWidget {
  const SigProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = SigNavigation.paletteOf(context);
    final progress = ref.watch(progressViewProvider);
    final player = ref.watch(playerControllerProvider).value?.player;
    return Scaffold(
      backgroundColor: p.backgroundTop,
      body: progress == null || player == null
          ? const SizedBox.shrink()
          : SigProfile(
              palette: p,
              progress: progress,
              profile: player.profile,
              onBack: () => Navigator.of(context).maybePop(),
              onBadge: (device) {
                if (device == player.profile.badge) return;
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
