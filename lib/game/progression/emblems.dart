import 'package:snap_circuit/game/levels/campaign_structure.dart';
import 'package:snap_circuit/game/progression/progress_view.dart';

/// A cosmetic earned by progress alone (Phase 16, D-070): no coins, no
/// purchases, no gameplay effect. All definitions live here.
final class Emblem {
  const Emblem({required this.id, required this.title});

  final String id;
  final String title;
}

/// The long-term cosmetic track: one emblem per completed world, plus the
/// landmark emblems at 1,000 / 2,500 / 5,000 / 7,500 completed levels.
/// Derived from saved progress, so nothing new is stored and nothing can
/// be bought.
abstract final class Emblems {
  /// Every emblem a campaign of [levels] levels offers, in order.
  static List<Emblem> all(int levels) => [
    for (var w = 0; w <= CampaignStructure.worldOf(levels); w++)
      if (CampaignStructure.firstOfWorld(w) +
              CampaignStructure.levelsPerWorld -
              1 <=
          levels)
        Emblem(
          id: 'world:$w',
          title: '${CampaignStructure.worldName(w)} powered',
        ),
    for (final l in CampaignStructure.landmarks)
      if (l < levels) Emblem(id: 'landmark:$l', title: '$l levels'),
  ];

  /// The emblems [view] has earned.
  static List<Emblem> earned(ProgressView view) => [
    for (final e in all(view.levels))
      if (_earned(e, view)) e,
  ];

  static bool _earned(Emblem e, ProgressView view) {
    final [kind, value] = e.id.split(':');
    final n = int.parse(value);
    return switch (kind) {
      'world' => view.worldCompletion(n) >= 1,
      _ => view.completedLevels >= n,
    };
  }
}
