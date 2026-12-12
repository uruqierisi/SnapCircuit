import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/state/game_session.dart';
import 'package:snap_circuit/services/content/campaign_loader.dart';
import 'package:snap_circuit/services/storage/save_repository.dart';
import 'package:snap_circuit/services/storage/save_store.dart';

/// On-device Phase 4 check: the bundled campaign loads and validates in a
/// background isolate, and a save written to the real app-support
/// directory survives a reload, including the active attempt.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('campaign loads and an attempt round-trips through disk', (
    tester,
  ) async {
    final watch = Stopwatch()..start();
    final campaign = await CampaignLoader(PlatformAssetBundle()).load();
    final loadMs = watch.elapsedMilliseconds;
    expect(campaign.levels, hasLength(100));

    final support = await getApplicationSupportDirectory();
    final dir = Directory('${support.path}/it_save_test');
    if (dir.existsSync()) dir.deleteSync(recursive: true);
    addTearDown(() => dir.deleteSync(recursive: true));

    const config = EconomyConfig.standard;
    final repo = SaveRepository(FileSaveStore(dir), config, () => 1000);
    final fresh = await repo.load(campaign);
    expect(fresh.source, SaveLoadSource.fresh);
    await repo.save(fresh.state);

    final started = fresh.state.startLevel(campaign, 1, config, nowMs: 1000);
    final player = (started as PlayerUpdated).state;
    final session = player.active!;
    final cell = session.puzzle.board.positions.firstWhere(
      (p) => session.puzzle.board.tileAt(p).rotatesMeaningfully,
    );
    final moved = (session.rotate(cell) as SessionAccepted).session;
    final next = (player.updateSession(moved) as PlayerUpdated).state;
    await repo.save(next);

    final reloaded = await repo.load(campaign);
    expect(reloaded.source, SaveLoadSource.primary);
    expect(reloaded.state.active?.puzzle, moved.puzzle);
    expect(reloaded.state.active?.movesUsed, 1);

    // Corrupt the current save: the previous good one must come back.
    File('${dir.path}/save.json').writeAsStringSync('{"broken');
    final recovered = await repo.load(campaign);
    expect(recovered.source, SaveLoadSource.backup);
    expect(
      recovered.state.active,
      isNull,
      reason: 'the save before the attempt',
    );

    // With both files unreadable the player restarts; the bad file is kept.
    File('${dir.path}/save.json.bak').writeAsStringSync('nope');
    final reset = await repo.load(campaign);
    expect(reset.source, SaveLoadSource.resetAfterCorruption);
    expect(
      dir.listSync().whereType<File>().any((f) => f.path.contains('.corrupt-')),
      isTrue,
    );

    // Reported in the test log; measured, not asserted.
    debugPrint('campaign load + validation on device: $loadMs ms');
  });
}
