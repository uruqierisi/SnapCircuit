import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/features/daily/daily_providers.dart';
import 'package:snap_circuit/features/events/sig_event_card.dart';
import 'package:snap_circuit/features/events/sig_events_sheet.dart';
import 'package:snap_circuit/features/gameplay/player_controller.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/events/event_config.dart';
import 'package:snap_circuit/game/events/event_definition.dart';
import 'package:snap_circuit/game/events/events_state.dart';
import 'package:snap_circuit/game/progression/player_events.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/progress_state.dart';
import 'package:snap_circuit/game/save/save_codec.dart';
import 'package:snap_circuit/game/state/session_phase.dart';
import 'package:snap_circuit/services/content/campaign_loader.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/real_fonts.dart';
import '../../helpers/sig_app.dart';
import '../../services/fake_save_store.dart';

const _events = EventConfig.standard;

int get _today => localDayAt(testNowMs);

String get _reactor => _events.scheduledOn(_today).first.id;

FakeSaveStore _saves({int unlocked = 20, EventsState? events}) {
  final fresh = PlayerState.initial(EconomyConfig.standard, nowMs: testNowMs);
  final state = PlayerState(
    progress: ProgressState(unlockedLevel: unlocked),
    wallet: fresh.wallet,
    lives: fresh.lives,
    events: events ?? EventsState.empty,
  );
  return FakeSaveStore()..primary = SaveCodec.encodeText(state);
}

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.tap(f);
  await pumpFrames(tester, total: const Duration(seconds: 1));
}

void main() {
  setUpAll(loadRealFonts);

  testWidgets('new players see no events entry', (tester) async {
    await bootToMenu(tester, saves: _saves(unlocked: 1));
    expect(find.text('EVENTS'), findsNothing);
  });

  testWidgets('a reached crate opens once from Home and is saved', (
    tester,
  ) async {
    final saves = _saves(
      events: EventsState({_reactor: const EventProgress(value: 9)}),
    );
    await bootToMenu(tester, saves: saves);
    await _tap(
      tester,
      find.bySemanticsLabel('Power events, a crate is ready to open'),
    );
    expect(find.byType(SigEventsSheet), findsOneWidget);
    expect(find.text('POWER REACTOR'), findsOneWidget);
    expect(find.text('CHARGE 9 / 56'), findsOneWidget);

    await _tap(
      tester,
      find.bySemanticsLabel('Energy crate at 8, ready to open'),
    );
    expect(find.byType(SigCrateSheet), findsOneWidget);
    expect(find.text('40 coins'), findsOneWidget, reason: 'contents shown');
    final before = player(tester).wallet.balance;

    // A rapid double tap opens it once.
    await tester.tap(find.text('OPEN CRATE'));
    await tester.tap(find.text('OPEN CRATE'), warnIfMissed: false);
    await pumpFrames(tester, total: const Duration(seconds: 1));
    expect(player(tester).wallet.balance, before + 40, reason: 'paid once');
    expect(player(tester).events.of(_reactor).claimed, {0});
    final saved = jsonDecode(saves.primary!) as Map<String, Object?>;
    expect(((saved['events']! as Map)[_reactor] as Map)['claimed'], [0]);

    // The opening cinematic, then back to the events sheet.
    await pumpFrames(tester, total: const Duration(seconds: 4));
    await _tap(tester, find.text('COLLECT'));
    expect(find.byType(SigCrateSheet), findsNothing);
    expect(find.bySemanticsLabel('Energy crate at 8, opened'), findsOneWidget);
    await _tap(tester, find.text('CLOSE'));
    expect(
      find.bySemanticsLabel(RegExp(r'^Power events, \d running$')),
      findsOneWidget,
    );
  });

  testWidgets('winning a level charges the reactor in the same save', (
    tester,
  ) async {
    final saves = _saves();
    await bootToGame(tester, saves: saves);
    final c = container(tester);
    final campaign = c.read(campaignProvider).value!;
    final session = active(tester);
    final witness = campaign.byId(session.levelId)!.solution.board;
    bool playing() => player(tester).active?.phase is Playing;
    for (final pos in witness.positions) {
      while (playing() &&
          active(tester).puzzle.board.tileAt(pos).ports !=
              witness.tileAt(pos).ports) {
        c.read(playerControllerProvider.notifier).play((s) => s.rotate(pos));
        await tester.pump(const Duration(milliseconds: 16));
      }
    }
    await pumpFrames(tester, total: const Duration(seconds: 3));
    final p = player(tester);
    expect(p.active, isNull, reason: 'settled');
    final stars = p.progress.starsFor(session.levelId);
    expect(stars, greaterThan(0));
    expect(p.events.of(_reactor).value, stars);
    final saved = jsonDecode(saves.primary!) as Map<String, Object?>;
    expect(((saved['events']! as Map)[_reactor] as Map)['value'], stars);
  });

  testWidgets('crates of long-ended events are delivered on Home', (
    tester,
  ) async {
    final old = _events.scheduledOn(_today - 21).first.id;
    await bootToMenu(
      tester,
      saves: _saves(events: EventsState({old: const EventProgress(value: 20)})),
    );
    await pumpFrames(tester);
    expect(player(tester).events.progress.containsKey(old), isFalse);
    expect(player(tester).wallet.balance, 200 + 40 + 40);
    expect(
      find.text('Crates from ended events were delivered to you.'),
      findsOneWidget,
    );
  });

  for (final (theme, p) in [
    ('light', SignaturePalette.light),
    ('dark', SignaturePalette.darkMode),
  ]) {
    for (final size in const [Size(320, 640), Size(393, 873)]) {
      testWidgets('event sheets fit ${size.width}x${size.height} in $theme', (
        tester,
      ) async {
        tester.view
          ..physicalSize = size
          ..devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final views = [
          for (final e in _events.scheduledOn(_today))
            EventView(
              event: e,
              value: e.template.milestones.first.target,
              claimed: const {},
              today: _today,
            ),
          EventView(
            event: ScheduledEvent(_events.reactor, _today - 8),
            value: 60,
            claimed: const {0, 1},
            today: _today,
          ),
        ];
        for (final sheet in <Widget>[
          SigEventsSheet(
            palette: p,
            views: views,
            now: DateTime(2026, 12, 14, 23, 50),
            onCrate: (_, _) {},
            onClose: () {},
          ),
          SigEventsSheet(
            palette: p,
            views: const [],
            now: DateTime(2026, 12, 14),
            onCrate: (_, _) {},
            onClose: () {},
          ),
          SigCrateSheet(
            palette: p,
            crate: _events.reactor.milestones.last.crate,
            onOpen: () async => null,
            onOpened: (_) async {},
            onClose: () {},
          ),
        ]) {
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: Align(alignment: Alignment.bottomCenter, child: sheet),
              ),
            ),
          );
          await tester.pump();
          expect(tester.takeException(), isNull);
          if (sheet is SigEventsSheet && sheet.views.isEmpty) {
            expect(
              find.text('No events right now. New ones start soon.'),
              findsOneWidget,
            );
          }
        }
      });
    }
  }

  test('countdown text', () {
    final e = _events.scheduledOn(_today).first;
    EventView at(int day) =>
        EventView(event: e, value: 0, claimed: const {}, today: day);
    expect(
      eventTimeLeft(at(e.startDay), DateTime(2026, 1, 1, 12)),
      '7 DAYS LEFT',
    );
    expect(
      eventTimeLeft(at(e.endDay - 1), DateTime(2026, 1, 1, 18, 30)),
      'ENDS IN 5H 30M',
    );
    expect(
      eventTimeLeft(at(e.endDay - 1), DateTime(2026, 1, 1, 23, 58)),
      'ENDS IN 2M',
    );
    expect(
      eventTimeLeft(at(e.endDay), DateTime(2026, 1, 1)),
      'ENDED · OPEN CRATES',
    );
  });
}
