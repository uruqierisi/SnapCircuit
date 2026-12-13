import 'package:snap_circuit/game/progression/progress_view.dart';

/// Fixed preview progress for the design lab, so its menu, map and
/// collection shots agree with Phase 5.4. Production screens take the
/// same [ProgressView] type built from the real save; this one is
/// constant sample data and never touches a save.
abstract final class SigProgressPreview {
  static const int levels = 100;

  /// The next level to play in the preview.
  static const int current = 45;

  /// Deterministic, varied best stars for completed preview levels.
  static int starsOf(int level) => level >= current
      ? 0
      : const [3, 2, 3, 3, 1, 3, 2, 3, 3, 2][(level * 7) % 10];

  static final ProgressView view = ProgressView(
    levels: levels,
    unlockedLevel: current,
    stars: [for (var l = 1; l <= levels; l++) starsOf(l)],
  );

  /// Preview HUD values (sample data, lab only).
  static const int lives = 5;
  static const int coins = 240;
}
