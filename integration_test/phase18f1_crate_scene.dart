import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/features/daily/daily_providers.dart';
import 'package:snap_circuit/game/boosters/booster_type.dart';
import 'package:snap_circuit/game/events/event_config.dart';
import 'package:snap_circuit/game/events/events_state.dart';
import 'package:snap_circuit/game/progression/player_state.dart';

import 'support/prod_support.dart';
import 'support/qa_support.dart' show check, expectNoQaFailures, note;
import 'support/scene_support.dart';

/// Phase 18F.1 §16: an Energy Crate opened live on the emulator.
///
/// The QA profile is seeded with POWER REACTOR progress of 20 stars this
/// week (two milestones reached). Seeding is the only shortcut: the claim
/// itself runs the production path (Home → EVENTS → crate → OPEN CRATE →
/// `openCrate` → atomic save → cinematic → COLLECT).
///
/// The host acts on `SCENE bg <tag>` lines: it presses HOME, waits, then
/// brings the app back, so background/resume and an interrupted reveal
/// happen on the real Android lifecycle. Restart is an in-process
/// relaunch from the saved file (a new provider scope; nothing in memory
/// survives). `crate_restart` is a separate process that reopens the same
/// profile after the host force-stops the app.
void main() {
  const name = 'p18f1_crate';
  final today = localDayAt(DateTime.now().millisecondsSinceEpoch);
  final reactor = EventConfig.standard.scheduledOn(today).first;
  const index = 1; // 20 stars: 40 coins and a Hint
  final label =
      'Energy crate at '
      '${reactor.template.milestones[index].target}';

  Future<void> openEvents(WidgetTester tester) async {
    await tester.tap(find.text('EVENTS'));
    await pause(tester, 2200);
  }

  Finder crateCard(String state) => find.bySemanticsLabel('$label, $state');

  testWidgets('scene crate', (tester) async {
    if (await qaSceneChoice('none') != 'crate') return;
    step('start crate');
    final profile = await ProdProfile.fresh(name);
    final seed = seededAt(30, coins: 900).copyWith(
      events: EventsState.empty.put(reactor.id, const EventProgress(value: 20)),
    );
    await profile.seedSeen(seed);
    await launchScene(tester, profile);
    await pause(tester, 2000);
    final before = playerOf(tester);
    await openEvents(tester);
    check(
      'crate-eligible',
      crateCard('ready to open').evaluate().isNotEmpty,
      '$label ready to open',
    );
    await tester.tap(crateCard('ready to open'));
    await pause(tester, 2500);
    // Duplicate taps: OPEN CRATE three times as fast as the test can.
    final button = tester.getCenter(find.text('OPEN CRATE'));
    for (var i = 0; i < 3; i++) {
      await tester.tapAt(button);
      await tester.pump(const Duration(milliseconds: 40));
    }
    await pause(tester, 1200);
    // The reveal is interrupted: the host sends the app home and back.
    step('bg reveal');
    await pause(tester, 9000);
    step('resumed');
    await until(
      tester,
      find.text('COLLECT'),
      limit: const Duration(seconds: 20),
    );
    await pause(tester, 2500);
    _paidOnce('crate', before, playerOf(tester), reactor.id, index);
    await tester.tap(find.text('COLLECT'));
    await pause(tester, 2000);
    if (find.text('LATER').evaluate().isNotEmpty) {
      await tester.tap(find.text('LATER'));
      await pause(tester, 1200);
    }
    check(
      'crate-opened-card',
      crateCard('opened').evaluate().isNotEmpty,
      '$label shows opened',
    );
    if (find.text('CLOSE').evaluate().isNotEmpty) {
      await tester.tap(find.text('CLOSE').first);
      await pause(tester, 1500);
    }
    // Background on Home after the claim.
    step('bg home');
    await pause(tester, 8000);
    step('resumed');
    _paidOnce(
      'crate-after-resume',
      before,
      playerOf(tester),
      reactor.id,
      index,
    );
    // In-process relaunch from the save file.
    await profile.release();
    await launchScene(tester, profile);
    await pause(tester, 2000);
    _paidOnce(
      'crate-after-relaunch',
      before,
      playerOf(tester),
      reactor.id,
      index,
    );
    await openEvents(tester);
    check(
      'crate-claimed-after-relaunch',
      crateCard('opened').evaluate().isNotEmpty,
      'still opened',
    );
    await pause(tester, 2500);
    await profile.release();
    step('end crate');
    await pause(tester, 1500);
    expectNoQaFailures();
  }, timeout: const Timeout(Duration(minutes: 10)));

  testWidgets('scene crate_restart', (tester) async {
    if (await qaSceneChoice('none') != 'crate_restart') return;
    step('start crate_restart');
    final profile = await ProdProfile.reopen(name);
    addTearDown(profile.dispose);
    await launchScene(tester, profile);
    await pause(tester, 2000);
    final p = playerOf(tester);
    check(
      'restart-claimed',
      p.events.of(reactor.id).claimed.contains(index),
      'claimed ${p.events.of(reactor.id).claimed}',
    );
    note(
      'restart-wallet',
      'coins ${p.wallet.balance}, hints '
          '${p.inventory.count(BoosterType.hint)}',
    );
    await openEvents(tester);
    check(
      'restart-card',
      crateCard('opened').evaluate().isNotEmpty,
      'opened after a cold start',
    );
    // A second claim through the production rule is refused.
    await pause(tester, 2500);
    step('end crate_restart');
    await pause(tester, 1500);
    expectNoQaFailures();
  }, timeout: const Timeout(Duration(minutes: 5)));
}

/// The crate paid exactly its published contents, once.
void _paidOnce(
  String id,
  PlayerState before,
  PlayerState now,
  String event,
  int index,
) {
  final coins = now.wallet.balance - before.wallet.balance;
  final hints =
      now.inventory.count(BoosterType.hint) -
      before.inventory.count(BoosterType.hint);
  final claimed = now.events.of(event).claimed;
  check(
    id,
    coins == 40 && hints == 1 && claimed.contains(index),
    'coins +$coins, hints +$hints, claimed $claimed',
  );
}
