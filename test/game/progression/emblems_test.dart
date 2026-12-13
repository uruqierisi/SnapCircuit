import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/levels/campaign_structure.dart';
import 'package:snap_circuit/game/progression/emblems.dart';
import 'package:snap_circuit/game/progression/progress_view.dart';

void main() {
  ProgressView cleared(int n, {int levels = CampaignStructure.levels}) =>
      ProgressView(
        levels: levels,
        unlockedLevel: (n + 1).clamp(1, levels),
        stars: [for (var l = 1; l <= levels; l++) l <= n ? 1 : 0],
      );

  test('the full campaign offers 20 world and 4 landmark emblems', () {
    final all = Emblems.all(CampaignStructure.levels);
    expect(all, hasLength(24));
    expect(all.map((e) => e.id).toSet(), hasLength(24));
  });

  test('the original 100-level campaign offers none (profile unchanged)', () {
    expect(Emblems.all(100), isEmpty);
  });

  test('emblems follow real progress only', () {
    expect(Emblems.earned(cleared(499)), isEmpty);
    expect(Emblems.earned(cleared(500)).map((e) => e.id), ['world:0']);
    expect(Emblems.earned(cleared(1000)).map((e) => e.id), [
      'world:0',
      'world:1',
      'landmark:1000',
    ]);
    expect(Emblems.earned(cleared(CampaignStructure.levels)), hasLength(24));
  });
}
