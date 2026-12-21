import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/save/save_codec.dart';
import 'package:snap_circuit/services/storage/save_repository.dart';

import '../game/progression/player_fixtures.dart';
import '../game/save/save_fixtures.dart';
import '../helpers/pump_app.dart';
import 'fake_save_store.dart';

void main() {
  final campaign = smallCampaign();
  late FakeSaveStore store;
  late SaveRepository repo;

  setUp(() {
    store = FakeSaveStore();
    repo = SaveRepository(store, EconomyConfig.standard, () => 5000);
  });

  test('no save means a fresh player', () async {
    final result = await repo.load(campaign);
    expect(result.source, SaveLoadSource.fresh);
    expect(result.state.wallet.balance, 200);
    expect(store.quarantined, isEmpty);
  });

  test('saves and loads the primary document', () async {
    final player = midAttemptPlayer();
    await repo.save(player);
    final result = await repo.load(campaign);
    expect(result.source, SaveLoadSource.primary);
    expect(result.state.wallet, player.wallet);
    expect(result.state.active?.attemptId, player.active?.attemptId);
  });

  test('a corrupt primary falls back to the backup', () async {
    await repo.save(midAttemptPlayer());
    store
      ..backup = store.primary
      ..primary = '{"saveVersion": 1, "trunc';
    final result = await repo.load(campaign);
    expect(result.source, SaveLoadSource.backup);
    expect(result.state.progress.unlockedLevel, 3);
  });

  test(
    'both unreadable: the bad file is kept and a new player starts',
    () async {
      store
        ..primary = 'not json'
        ..backup = '{"saveVersion": 99}';
      final result = await repo.load(campaign);
      expect(result.source, SaveLoadSource.resetAfterCorruption);
      expect(store.quarantined, ['not json']);
      expect(result.state.wallet.balance, 200);
    },
  );

  test('a missing primary with a good backup recovers it', () async {
    store.backup = SaveCodec.encodeText(midAttemptPlayer());
    final result = await repo.load(campaign);
    expect(result.source, SaveLoadSource.backup);
    expect(store.quarantined, isEmpty);
  });

  test('a discarded attempt is reported', () async {
    store.primary = SaveCodec.encodeText(midAttemptPlayer())
        .replaceFirst('"levelId":"c003"', '"levelId":"c404"');
    final result = await repo.load(campaign);
    expect(result.source, SaveLoadSource.primary);
    expect(result.discardedAttempt, isTrue);
    expect(result.state.active, isNull);
  });

  test('a v11 private-reset save loads as itself after the v12 upgrade, '
      'never as a new player', () async {
    store.primary = File(
      'test/fixtures/saves/v11_reset_rewarded_mid_attempt.json',
    ).readAsStringSync();
    final result = await repo.load(bundledCampaign());
    expect(result.source, SaveLoadSource.primary);
    expect(store.quarantined, isEmpty);
    expect(result.state.progress.rewardedStars, isNotEmpty);
    expect(result.state.active, isNotNull);
  });
}
