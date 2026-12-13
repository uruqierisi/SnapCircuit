import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snap_circuit/app/shell/hub_tab.dart';
import 'package:snap_circuit/app/shell/sig_navigation.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/features/celebrations/sig_celebration_overlay.dart';
import 'package:snap_circuit/features/events/event_providers.dart';
import 'package:snap_circuit/features/gameplay/player_controller.dart';
import 'package:snap_circuit/features/settings/feedback_provider.dart';
import 'package:snap_circuit/features/settings/preferences_controller.dart';
import 'package:snap_circuit/game/progression/player_celebrations.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/services/content/campaign_loader.dart';

bool _presenting = false;

/// Presents every milestone the saved progress has reached and not yet
/// celebrated (Phase 11.5, D-065), then returns. The milestones are
/// recorded in the save **before** they are shown, so each is presented
/// exactly once, even if the app closes mid-animation. Does nothing when
/// nothing is pending, so it is safe to call at every natural break.
Future<void> celebratePending(BuildContext context, WidgetRef ref) async {
  if (_presenting) return;
  final player = ref.read(playerControllerProvider).value?.player;
  final campaign = ref.read(campaignProvider).value;
  if (player == null || campaign == null) return;
  final events = ref.read(eventConfigProvider);
  final pending = player.pendingCelebrations(campaign, events);
  if (pending.isEmpty) return;
  _presenting = true;
  try {
    final saved = await ref
        .read(playerControllerProvider.notifier)
        .command((p, _, _, _) => PlayerUpdated(p.markCelebrated(pending)));
    if (saved is! PlayerUpdated || !context.mounted) return;
    final palette = SigNavigation.paletteOf(context);
    final still =
        ref.read(preferencesControllerProvider).reducedMotion ||
        MediaQuery.disableAnimationsOf(context);
    final exit = await showGeneralDialog<CelebrationExit>(
      context: context,
      barrierColor: Colors.transparent,
      transitionDuration: still ? Duration.zero : SigMotion.panelIn,
      transitionBuilder: (_, animation, _, child) =>
          FadeTransition(opacity: animation, child: child),
      pageBuilder: (dialog, _, _) => SigCelebrationOverlay(
        palette: palette,
        milestones: pending,
        still: still,
        feedback: ref.read(feedbackProvider),
        onExit: (e) => Navigator.of(dialog).pop(e),
      ),
    );
    if (exit == CelebrationExit.viewCollection && context.mounted) {
      SigNavigation.hub(context, ref, SigHubTab.devices);
    }
  } finally {
    _presenting = false;
  }
}

/// Shows celebrations still pending when the hub is on screen (after a
/// restart mid-celebration, or a level left from its victory by MENU).
class SigCelebrationGate extends ConsumerWidget {
  const SigCelebrationGate({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Milestones depend on progress, events and what was presented, never
    // on gameplay moves: rebuild only when those change (10,000 levels).
    final watched = ref.watch(
      playerControllerProvider.select((s) {
        final p = s.value?.player;
        return p == null
            ? null
            : (p.progress, p.events, p.celebrated, p.active == null);
      }),
    );
    final player = ref.read(playerControllerProvider).value?.player;
    final campaign = ref.watch(campaignProvider).value;
    if (watched != null &&
        player != null &&
        campaign != null &&
        player.active == null &&
        player
            .pendingCelebrations(campaign, ref.read(eventConfigProvider))
            .isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted && (ModalRoute.of(context)?.isCurrent ?? false)) {
          unawaited(celebratePending(context, ref));
        }
      });
    }
    return child;
  }
}
