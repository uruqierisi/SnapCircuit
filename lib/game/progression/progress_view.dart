import 'package:snap_circuit/game/levels/campaign.dart';
import 'package:snap_circuit/game/levels/campaign_structure.dart';
import 'package:snap_circuit/game/progression/campaign_sectors.dart';
import 'package:snap_circuit/game/progression/device_roster.dart';
import 'package:snap_circuit/game/progression/device_unlocks.dart';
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
    final levels = campaign.length;
    // From the saved stars, not the level data: most segments are not in
    // memory (Phase 16), and this stays O(completed levels).
    final stars = List<int>.filled(levels, 0);
    for (final MapEntry(:key, :value) in progress.bestStars.entries) {
      final n = CampaignStructure.numberOf(key);
      if (n != null && n <= levels) stars[n - 1] = value.clamp(0, 3);
    }
    return ProgressView(
      levels: levels,
      unlockedLevel: progress.unlockedLevel.clamp(1, levels),
      stars: stars,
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
  /// 100-level sectors in the campaign (Phase 16): 1 for the original
  /// campaign, 100 for the full one.
  int get zones => CampaignStructure.sectorOf(levels) + 1;

  /// Worlds in the campaign.
  int get worlds => CampaignStructure.worldOf(levels) + 1;

  /// The 100-level sector holding the current level.
  int get currentZone => CampaignStructure.sectorOf(current);

  /// Whether the first level of 100-level sector [zone] is unlocked.
  bool isZoneOpen(int zone) =>
      zone >= 0 &&
      zone < zones &&
      isUnlocked(CampaignStructure.firstOfSector(zone));

  /// Levels completed in [first]…[last] (clamped to the campaign).
  int completedIn(int first, int last) {
    var done = 0;
    for (var l = first < 1 ? 1 : first; l <= last && l <= levels; l++) {
      if (_stars[l - 1] > 0) done++;
    }
    return done;
  }

  /// Completed share (0…1) of 100-level sector [zone].
  double zoneCompletion(int zone) {
    final first = CampaignStructure.firstOfSector(zone);
    final last = (first + CampaignStructure.levelsPerSector - 1).clamp(
      1,
      levels,
    );
    return last < first ? 0 : completedIn(first, last) / (last - first + 1);
  }

  /// Completed share (0…1) of [world].
  double worldCompletion(int world) {
    final first = CampaignStructure.firstOfWorld(world);
    final last = (first + CampaignStructure.levelsPerWorld - 1).clamp(
      1,
      levels,
    );
    return last < first ? 0 : completedIn(first, last) / (last - first + 1);
  }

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

  /// Whether the collection shows [device] as revealed: its unlock level
  /// has been completed (the power source is always known).
  bool isRevealed(DeviceModel device) {
    if (device == DeviceModel.source) return true;
    final milestone = DeviceUnlocks.levelOf(device, levels: levels);
    return milestone != null && isCompleted(milestone);
  }

  int get revealedDevices => DeviceModel.collectable.where(isRevealed).length;

  /// The next device to collect and the level that collects it, or null
  /// when every device this campaign offers is collected.
  (DeviceModel, int)? get nextDevice {
    (DeviceModel, int)? best;
    for (final d in DeviceModel.collectable) {
      final at = DeviceUnlocks.levelOf(d, levels: levels);
      if (at == null || isCompleted(at)) continue;
      if (best == null || at < best.$2) best = (d, at);
    }
    return best;
  }

  /// Devices this campaign can collect.
  int get collectableDevices => DeviceModel.collectable
      .where((d) => DeviceUnlocks.levelOf(d, levels: levels) != null)
      .length;
}
