import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/boosters/booster_type.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/progression/campaign_reset.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/save/save_codec.dart';
import 'package:snap_circuit/game/save/save_format_exception.dart';
import 'package:snap_circuit/services/storage/campaign_reset_service.dart';
import 'package:snap_circuit/services/storage/save_repository.dart';
import 'package:snap_circuit/services/storage/save_store.dart';

import '../../game/progression/reset_fixtures.dart';

/// A store whose next write fails, like a crash mid-save.
final class _CrashingStore implements SaveStore {
  _CrashingStore(this.inner);
  final SaveStore inner;
  bool crashNextWrite = false;

  @override
  Future<String?> readPrimary() => inner.readPrimary();
  @override
  Future<String?> readBackup() => inner.readBackup();
  @override
  Future<String?> quarantine({required int nowMs}) =>
      inner.quarantine(nowMs: nowMs);
  @override
  Future<void> write(String text) async {
    if (crashNextWrite) {
      crashNextWrite = false;
      throw const FileSystemException('simulated crash');
    }
    await inner.write(text);
  }
}

void main() {
  late Directory dir;
  late FileSaveStore files;
  late String original;
  // One second after the lives' regeneration anchor: still 3 lives.
  const nowMs = 1797800001000;

  Future<PlayerState> decode(String text) async =>
      SaveCodec.decodeText(text, longCampaign()).state;

  CampaignResetService service({SaveStore? store, SaveDecoder? decoder}) =>
      CampaignResetService(
        directory: dir,
        store: store ?? files,
        decode: decoder ?? decode,
        config: EconomyConfig.standard,
        nowMs: () => nowMs,
      );

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('campaign_reset_');
    files = FileSaveStore(dir);
    original = ownerSaveText();
    await files.write(original);
  });

  tearDown(() => dir.delete(recursive: true));

  test('status shows the save as it is', () async {
    final s = await service().status();
    expect(s.phase, ResetPhase.none);
    expect(s.current.level, 347);
    expect(s.current.world, 1);
    expect(s.current.coins, 12345);
    expect(s.current.boosters, {
      'hammer': 4,
      'hint': 7,
      'undo': 2,
      'shuffle': 5,
      'freeTurn': 3,
    });
    expect(s.current.lives, 3);
    expect(s.canRestore, isFalse);
  });

  test('reset backs up the exact save and keeps the inventory', () async {
    final s = await service().reset();
    expect(s.phase, ResetPhase.applied);
    expect(s.canRestore, isTrue);
    expect(s.current.level, 1);
    expect(s.current.stars, 0);
    expect(s.before!.level, 347);
    expect(s.before!.sameInventory(s.current), isTrue);
    expect(s.current.lives, s.before!.lives);
    final svc = service();
    expect(await svc.backupFile.readAsString(), original);
    final saved = await decode((await files.readPrimary())!);
    final first = await decode(original);
    expect(CampaignReset.violations(first, saved), isEmpty);
  });

  test('the normal game loads the reset save (update path)', () async {
    await service().reset();
    final loaded = await SaveRepository(
      files,
      EconomyConfig.standard,
      () => nowMs,
    ).load(longCampaign());
    expect(loaded.source, SaveLoadSource.primary);
    expect(loaded.state.progress.unlockedLevel, 1);
    expect(loaded.state.wallet.balance, 12345);
    expect(loaded.state.inventory.count(BoosterType.hint), 7);
  });

  test('a second reset is refused', () async {
    await service().reset();
    final again = service();
    await expectLater(again.reset(), throwsA(isA<ResetAborted>()));
    expect((await again.status()).phase, ResetPhase.applied);
  });

  test('restore puts the original save back byte for byte', () async {
    await service().reset();
    final s = await service().restore();
    expect(s.phase, ResetPhase.restored);
    expect(await files.readPrimary(), original);
    expect(s.current.level, 347);
    expect(s.canRestore, isFalse);
    // A restored save may be reset again.
    expect((await service().reset()).phase, ResetPhase.applied);
  });

  test('confirming ends restoring; the backup file stays', () async {
    await service().reset();
    final s = await service().confirm();
    expect(s.phase, ResetPhase.confirmed);
    expect(s.canRestore, isFalse);
    await expectLater(service().restore(), throwsA(isA<ResetAborted>()));
    await expectLater(service().reset(), throwsA(isA<ResetAborted>()));
    expect(service().backupFile.existsSync(), isTrue);
  });

  test('a backup that does not validate aborts before any change', () async {
    var calls = 0;
    final svc = service(
      decoder: (text) async {
        if (++calls > 1) throw const SaveFormatException('save', 'bad copy');
        return decode(text);
      },
    );
    await expectLater(svc.reset(), throwsA(isA<ResetAborted>()));
    expect(await files.readPrimary(), original);
    expect((await service().status()).phase, ResetPhase.none);
  });

  test('an unreadable save is never reset', () async {
    await files.write('{"saveVersion": 11, "broken": true}');
    await expectLater(service().reset(), throwsA(isA<ResetAborted>()));
    expect(service().backupFile.existsSync(), isFalse);
  });

  group('interrupted reset', () {
    test('a crash before the save was written leaves the original', () async {
      final store = _CrashingStore(files)..crashNextWrite = true;
      await expectLater(
        service(store: store).reset(),
        throwsA(isA<FileSystemException>()),
      );
      final s = await service().status();
      expect(s.phase, ResetPhase.none);
      expect(await files.readPrimary(), original);
      expect((await service().reset()).phase, ResetPhase.applied);
    });

    test('a crash after the save was written completes the reset', () async {
      final svc = service();
      await svc.reset();
      // As if the app died before the journal said "applied".
      final journal = jsonDecode(
        await svc.journalFile.readAsString(),
      ) as Map<String, Object?>;
      await svc.journalFile.writeAsString(
        jsonEncode({...journal, 'phase': 'none', 'pending': true}),
      );
      final s = await service().status();
      expect(s.phase, ResetPhase.applied);
      expect(s.canRestore, isTrue);
      expect(s.current.level, 1);
      await service().restore();
      expect(await files.readPrimary(), original);
    });
  });
}
