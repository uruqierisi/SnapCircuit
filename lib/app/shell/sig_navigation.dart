import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snap_circuit/app/shell/hub_tab.dart';
import 'package:snap_circuit/app/shell/progress_provider.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/features/gameplay/player_controller.dart';
import 'package:snap_circuit/features/gameplay/sig_gameplay_screen.dart';
import 'package:snap_circuit/features/profile/sig_profile_screen.dart';
import 'package:snap_circuit/features/settings/feedback_provider.dart';
import 'package:snap_circuit/features/settings/sig_settings_screen.dart';
import 'package:snap_circuit/game/daily/daily_challenge.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/services/audio/sig_feedback.dart';

/// Plain [Navigator] routes between the Signature screens (D-006).
abstract final class SigNavigation {
  static SignaturePalette paletteOf(BuildContext context) =>
      SignaturePalette.forBrightness(Theme.of(context).brightness);

  static Future<void> _push(BuildContext context, WidgetRef ref, Widget page) {
    ref.read(feedbackProvider).play(SigSound.ui);
    return Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => page));
  }

  /// Opens [level]. A saved attempt on another level is finished first
  /// (the engine allows one attempt at a time), and the player is told.
  static Future<void> play(BuildContext context, WidgetRef ref, int level) {
    final progress = ref.read(progressViewProvider);
    if (progress == null || !progress.isUnlocked(level)) {
      return Future.value();
    }
    final attempt = ref.read(attemptLevelProvider);
    var target = level;
    if (attempt != null && attempt != level) {
      target = attempt;
      _inProgress(context, attempt);
    }
    return _push(context, ref, SigGameplayScreen(level: target));
  }

  /// Plays today's daily challenge [puzzle] (Phase 9): starts it, or
  /// resumes it, unless a campaign attempt must be finished first.
  static Future<void> challenge(
    BuildContext context,
    WidgetRef ref,
    DailyPuzzle puzzle,
  ) async {
    final attempt = ref.read(attemptLevelProvider);
    if (attempt != null && attempt != 0) {
      _inProgress(context, attempt);
      return _push(context, ref, SigGameplayScreen(level: attempt));
    }
    if (attempt == null) {
      final outcome = await ref
          .read(playerControllerProvider.notifier)
          .startChallenge(puzzle.level);
      if (outcome is PlayerRejected || !context.mounted) return;
    }
    return _push(context, ref, const SigGameplayScreen(level: 0));
  }

  static void _inProgress(BuildContext context, int attempt) {
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(
        content: Text(
          attempt == 0
              ? "Today's challenge is in progress. Finish it first."
              : 'Level $attempt is in progress. Finish it first.',
        ),
      ),
    );
  }

  /// Shows a hub destination (Levels, Devices), closing anything above
  /// the hub (a finished level, settings).
  static void hub(BuildContext context, WidgetRef ref, SigHubTab tab) {
    ref.read(feedbackProvider).play(SigSound.ui);
    ref.read(hubTabProvider.notifier).select(tab);
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  static Future<void> settings(BuildContext context, WidgetRef ref) =>
      _push(context, ref, const SigSettingsScreen());

  static Future<void> profile(BuildContext context, WidgetRef ref) =>
      _push(context, ref, const SigProfileScreen());

  static void back(BuildContext context, WidgetRef ref) {
    ref.read(feedbackProvider).play(SigSound.ui);
    unawaited(Navigator.of(context).maybePop());
  }
}
