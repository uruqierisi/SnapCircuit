import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/core/constants/app_constants.dart';
import 'package:snap_circuit/features/settings/feedback_provider.dart';
import 'package:snap_circuit/features/settings/preferences_controller.dart';
import 'package:snap_circuit/features/settings/sig_settings.dart';
import 'package:snap_circuit/features/settings/theme_mode_controller.dart';
import 'package:snap_circuit/services/audio/sig_feedback.dart';

/// Settings bound to the persisted preferences and theme choice.
class SigSettingsScreen extends ConsumerWidget {
  const SigSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(preferencesControllerProvider);
    final theme = ref.watch(themeModeControllerProvider);
    final p = SignaturePalette.forBrightness(Theme.of(context).brightness);
    final controller = ref.read(preferencesControllerProvider.notifier);
    void click() => ref.read(feedbackProvider).play(SigSound.ui);
    return Scaffold(
      backgroundColor: p.backgroundTop,
      body: SigSettings(
        palette: p,
        data: (prefs: prefs, theme: theme),
        onMusic: (on) {
          controller.setMusic(on);
          click();
        },
        onSound: (on) {
          controller.setSound(on);
          // Confirms the change audibly only when sound is now on.
          click();
        },
        onHaptics: (on) {
          controller.setHaptics(on);
          click();
        },
        onReducedMotion: (on) {
          controller.setReducedMotion(on);
          click();
        },
        onTheme: (mode) {
          ref.read(themeModeControllerProvider.notifier).select(mode);
          click();
        },
        onLicences: () => showLicensePage(
          context: context,
          applicationName: AppConstants.displayName,
          applicationLegalese: AppConstants.attribution,
        ),
        onBack: () {
          click();
          Navigator.of(context).maybePop();
        },
      ),
    );
  }
}
