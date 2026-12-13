import 'package:snap_circuit/game/levels/campaign.dart';
import 'package:snap_circuit/game/progression/campaign_sectors.dart';
import 'package:snap_circuit/game/progression/device_roster.dart';
import 'package:snap_circuit/game/progression/progress_state.dart';

/// A read-only view of the player's campaign progress, by level number,
/// for the menu, map and collection. It derives everything from the saved
/// [ProgressState]; it never changes it.
final class ProgressView {
  ProgressView({
    required this.levels,
    required this.unlockedLevel,
    required List<int> stars,
  }) : _stars = List.unmodifiable(stars) {
    if (levels < 1) throw ArgumentError.value(levels, 'levels');
    if (stars.length != levels) throw ArgumentError.value(stars, 'stars');
    if (unlockedLevel < 1 || unlockedLevel > levels) {
      throw ArgumentError.value(unlockedLevel, 'unlockedLevel');
    }
  }

  /// The real progress of [progress] over [campaign].
  factory ProgressView.of(ProgressState progress, Campaign campaign) {
    final levels = campaign.levels.length;
    return ProgressView(
      levels: levels,
      unlockedLevel: progress.unlockedLevel.clamp(1, levels),
      stars: [for (final l in campaign.levels) progress.starsFor(l.id)],
    );
  }

  /// Campaign length.
  final int levels;

  /// The highest level the player may open (the next one to play).
  final int unlockedLevel;
  final List<int> _stars;

  /// The level PLAY opens: the highest unlocked level.
  int get current => unlockedLevel;

  int get sectors => CampaignSectors.countFor(levels);

  /// Best stars of [level] (0 when never completed or out of range).
  int starsOf(int level) =>
      level >= 1 && level <= levels ? _stars[level - 1] : 0;

  bool isCompleted(int level) => starsOf(level) > 0;

  /// Whether [level] can be opened (the progression rule is
  /// [ProgressState.isUnlocked]; this view only mirrors it).
  bool isUnlocked(int level) => level >= 1 && level <= unlockedLevel;

  int get completedLevels => _stars.where((s) => s > 0).length;

  int get totalStars => _stars.fold(0, (sum, s) => sum + s);

  /// Levels finished with all three stars.
  int get perfectLevels => _stars.where((s) => s >= 3).length;

  /// Stars earned in [sector] and the most it can give.
  (int, int) sectorStars(int sector) {
    final first = sector * CampaignSectors.size + 1;
    final last = (first + CampaignSectors.size - 1).clamp(1, levels);
    var got = 0;
    for (var l = first; l <= last; l++) {
      got += starsOf(l);
    }
    return (got, (last - first + 1) * 3);
  }

  /// Levels of [sector] completed so far.
  int sectorCompleted(int sector) {
    final first = sector * CampaignSectors.size + 1;
    var done = 0;
    for (var l = first; l < first + CampaignSectors.size; l++) {
      if (isCompleted(l)) done++;
    }
    return done;
  }

  /// Whether the collection shows [device] as revealed: its milestone
  /// level has been completed (the power source is always known).
  bool isRevealed(DeviceModel device) {
    if (device == DeviceModel.source) return true;
    final milestone = CampaignSectors.milestoneOf(device, levels: levels);
    return milestone != null && isCompleted(milestone);
  }

  int get revealedDevices => DeviceModel.collectable.where(isRevealed).length;
}
