import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:snap_circuit/features/settings/preferences_controller.dart';
import 'package:snap_circuit/services/audio/sig_feedback.dart';

/// The live sound and haptics output, created at the composition root
/// (`main.dart`). Null in tests and tools: feedback is then silent.
final feedbackOutputProvider = Provider<SigFeedbackLive?>((ref) => null);

/// Feedback for gameplay and navigation. It follows the player's sound and
/// haptics preferences as they change.
final feedbackProvider = Provider<SigFeedback>((ref) {
  final live = ref.watch(feedbackOutputProvider);
  if (live == null) return const SigFeedbackSilent();
  void apply(GamePreferences p) => live
    ..sound = p.sound
    ..haptics = p.haptics;
  apply(ref.read(preferencesControllerProvider));
  ref.listen(preferencesControllerProvider, (_, next) => apply(next));
  return live;
});
