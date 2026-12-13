import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snap_circuit/app/shell/progress_provider.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/features/gameplay/sig_gameplay_screen.dart';
import 'package:snap_circuit/features/progression/sig_collection.dart';
import 'package:snap_circuit/features/progression/sig_map.dart';
import 'package:snap_circuit/features/settings/feedback_provider.dart';
import 'package:snap_circuit/features/settings/sig_settings_screen.dart';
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
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(
          content: Text('Level $attempt is in progress. Finish it first.'),
        ),
      );
    }
    return _push(context, ref, SigGameplayScreen(level: target));
  }

  static Future<void> map(BuildContext context, WidgetRef ref) =>
      _push(context, ref, const SigMapScreen());

  static Future<void> devices(BuildContext context, WidgetRef ref) =>
      _push(context, ref, const SigCollectionScreen());

  static Future<void> settings(BuildContext context, WidgetRef ref) =>
      _push(context, ref, const SigSettingsScreen());

  static void back(BuildContext context, WidgetRef ref) {
    ref.read(feedbackProvider).play(SigSound.ui);
    unawaited(Navigator.of(context).maybePop());
  }
}

/// The level map, bound to the real progress.
class SigMapScreen extends ConsumerWidget {
  const SigMapScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(progressViewProvider);
    final p = SigNavigation.paletteOf(context);
    return Scaffold(
      backgroundColor: p.backgroundTop,
      body: progress == null
          ? const SizedBox.shrink()
          : SigLevelMap(
              palette: p,
              progress: progress,
              onLevel: (n) => unawaited(SigNavigation.play(context, ref, n)),
              onBack: () => SigNavigation.back(context, ref),
            ),
    );
  }
}

/// The device collection, bound to the real progress.
class SigCollectionScreen extends ConsumerWidget {
  const SigCollectionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(progressViewProvider);
    final p = SigNavigation.paletteOf(context);
    return Scaffold(
      backgroundColor: p.backgroundTop,
      body: progress == null
          ? const SizedBox.shrink()
          : SigCollection(
              palette: p,
              progress: progress,
              onBack: () => SigNavigation.back(context, ref),
            ),
    );
  }
}
