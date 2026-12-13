import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/features/gameplay/player_controller.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/state/game_session.dart';
import 'package:snap_circuit/game/state/session_phase.dart';
import 'package:snap_circuit/services/content/campaign_loader.dart';
import 'package:snap_circuit/services/storage/save_repository.dart';

import '../../game/progression/player_fixtures.dart';
import '../../services/fake_save_store.dart';

void main() {
  final campaign = smallCampaign();
  late FakeSaveStore store;
  var now = 1000;

  ProviderContainer container() {
    final c = ProviderContainer(
      overrides: [
        campaignBaseProvider.overrideWith((ref) async => campaign),
        saveRepositoryProvider.overrideWithValue(
          SaveRepository(store, EconomyConfig.standard, () => now),
        ),
        clockProvider.overrideWithValue(() => now),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  PlayerController controller(ProviderContainer c) =>
      c.read(playerControllerProvider.notifier);

  Future<PlayerState> player(ProviderContainer c) async =>
      (await c.read(playerControllerProvider.future)).player;

  setUp(() {
    store = FakeSaveStore();
    now = 1000;
  });

  test('a first launch starts a fresh player', () async {
    final c = container();
    final snapshot = await c.read(playerControllerProvider.future);
    expect(snapshot.loadedFrom, SaveLoadSource.fresh);
    expect(snapshot.player.wallet.balance, 200);
    expect(store.primary, isNull, reason: 'nothing to save yet');
  });

  test('every committed command is saved before it is shown', () async {
    final c = container();
    await player(c);
    final outcome = await controller(c).startLevel(1);
    expect(outcome, isA<PlayerUpdated>());
    expect(store.primary, contains('"attemptId":"a1"'));
    final p = await player(c);
    expect(p.active?.attemptId, 'a1');
  });

  test('refused commands change and save nothing', () async {
    final c = container();
    await player(c);
    expect(await controller(c).startLevel(3), isA<PlayerRejected>());
    expect(store.primary, isNull);
    await controller(c).startLevel(1);
    final saved = store.primary;
    final session = (await player(c)).active!;
    final refused = session.rotate(const GridPosition(9, 9));
    expect(await controller(c).applySession(refused), isNull);
    expect(store.primary, saved);
  });

  test('a restart resumes the saved attempt exactly', () async {
    final first = container();
    await player(first);
    await controller(first).startLevel(1);
    var session = (await player(first)).active!;
    session = accepted(session.rotate(firstRotatable(session.puzzle.board)));
    await controller(first).applySession(SessionAccepted(session));

    final second = container();
    final resumed = await c2Player(second);
    expect(resumed.active?.attemptId, 'a1');
    expect(resumed.active?.puzzle, session.puzzle);
    expect(resumed.active?.movesUsed, 1);
  });

  test('a win is rewarded once even if settle is repeated', () async {
    final c = container();
    await player(c);
    await controller(c).startLevel(1);
    final won = playWitness((await player(c)).active!, campaign.levels[0]);
    expect(won.phase, isA<Won>());
    await controller(c).applySession(SessionAccepted(won));
    final results = await Future.wait([
      controller(c).settle(),
      controller(c).settle(),
    ]);
    expect(results.whereType<PlayerUpdated>(), hasLength(1));
    expect(results.whereType<PlayerRejected>(), hasLength(1));
    final p = await player(c);
    expect(p.wallet.balance, 240);
    expect(p.progress.unlockedLevel, 2);
    final reloaded = await c2Player(container());
    expect(reloaded.wallet.balance, 240);
    expect(reloaded.active, isNull);
  });

  test(
    'a failure costs one life, persisted with the cleared attempt',
    () async {
      final c = container();
      await player(c);
      await controller(c).startLevel(1);
      final played = accepted(
        (await player(c)).active!
            .rotate(firstRotatable((await player(c)).active!.puzzle.board)),
      );
      await controller(c).applySession(SessionAccepted(played));
      await controller(c).applySession(played.leave());
      now = 2000;
      await controller(c).settle();
      expect(await controller(c).settle(), isA<PlayerRejected>());
      final reloaded = await c2Player(container());
      expect(reloaded.lives.count, 4);
      expect(reloaded.lives.regenAnchorMs, 2000);
    },
  );

  test(
    'a failed write keeps the previous state and reports the error',
    () async {
      final c = container();
      await player(c);
      store.failWrites = true;
      await expectLater(controller(c).startLevel(1), throwsA(isA<DiskFull>()));
      expect((await player(c)).active, isNull);
      store.failWrites = false;
      expect(await controller(c).startLevel(1), isA<PlayerUpdated>());
    },
  );

  test('lives regenerate while the app was closed', () async {
    final c = container();
    await player(c);
    await controller(c).startLevel(1);
    final s = (await player(c)).active!;
    final played = accepted(s.rotate(firstRotatable(s.puzzle.board)));
    await controller(c).applySession(played.leave());
    await controller(c).settle();
    now += EconomyConfig.standard.lifeRegen.inMilliseconds;
    final later = await c2Player(container());
    expect(later.lives.count, 5);
  });

  group('play (write-behind)', () {
    GridPosition rotatable(GameSession s) =>
        s.puzzle.board.positions.firstWhere((p) {
          final t = s.puzzle.board.tileAt(p);
          return !t.locked && t.type.period > 1;
        });

    test('applies synchronously and coalesces saves', () async {
      final c = container();
      await player(c);
      await controller(c).startLevel(1);
      final writesBefore = store.writes;
      final session = (await player(c)).active!;
      final cell = rotatable(session);
      for (var i = 0; i < 4; i++) {
        final r = controller(c).play((s) => s.rotate(cell));
        expect(r, isA<SessionAccepted>());
      }
      // Published immediately, before any save completes.
      final now = c.read(playerControllerProvider).value!.player.active!;
      expect(now.movesUsed, 4);
      await controller(c).flush();
      expect(store.writes - writesBefore, lessThanOrEqualTo(2));
      expect(store.primary, contains('"movesUsed":4'));
    });

    test('a rejected command changes and saves nothing', () async {
      final c = container();
      await player(c);
      await controller(c).startLevel(1);
      final before = store.writes;
      final r = controller(c).play((s) => s.rotate(const GridPosition(99, 0)));
      expect(r, isA<SessionRejected>());
      await controller(c).flush();
      expect(store.writes, before);
    });

    test('is ignored without an attempt or while committing', () async {
      final c = container();
      await player(c);
      expect(controller(c).play((s) => s.pause()), isNull);
      await controller(c).startLevel(1);
      final pending = controller(c).startLevel(2);
      // startLevel(2) is in flight; play may run before or after it, but
      // never on a half-saved state.
      controller(c).play((s) => s.pause());
      await pending;
      await controller(c).flush();
    });

    test('a failed background save keeps the state and retries', () async {
      final c = container();
      await player(c);
      await controller(c).startLevel(1);
      final cell = rotatable((await player(c)).active!);
      store.failWrites = true;
      controller(c).play((s) => s.rotate(cell));
      await controller(c).flush();
      expect(
        c.read(playerControllerProvider).value!.player.active!.movesUsed,
        1,
      );
      store.failWrites = false;
      controller(c).play((s) => s.rotate(cell));
      await controller(c).flush();
      expect(store.primary, contains('"movesUsed":2'));
    });
  });
}

Future<PlayerState> c2Player(ProviderContainer c) async =>
    (await c.read(playerControllerProvider.future)).player;
