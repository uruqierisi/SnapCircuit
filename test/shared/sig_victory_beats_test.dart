import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/levels/level_prestige.dart';
import 'package:snap_circuit/services/audio/sig_feedback.dart';
import 'package:snap_circuit/shared/signature/sig_victory_beats.dart';

/// Phase 18C Part 2 §7/§11: each prestige opens with its own fanfare,
/// once, and the stars and coins keep their beats.
void main() {
  List<SigSound> all(LevelPrestige prestige) =>
      SigVictoryBeats.between(0, 1, stars: 3, reward: 40, prestige: prestige);

  test('each prestige has its own fanfare, played once', () {
    for (final (prestige, fanfare) in const [
      (LevelPrestige.normal, SigSound.victory),
      (LevelPrestige.hard, SigSound.victoryHard),
      (LevelPrestige.superHard, SigSound.victorySuperHard),
    ]) {
      final sounds = all(prestige);
      expect(sounds.first, fanfare);
      expect(
        sounds.where(
          (s) =>
              s == SigSound.victory ||
              s == SigSound.victoryHard ||
              s == SigSound.victorySuperHard,
        ),
        hasLength(1),
      );
      expect(sounds.where((s) => s == SigSound.star), hasLength(3));
      expect(sounds, contains(SigSound.coin));
    }
  });
}
