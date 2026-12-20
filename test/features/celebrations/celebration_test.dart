import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/shell/hub_tab.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/features/celebrations/celebration_timeline.dart';
import 'package:snap_circuit/features/celebrations/sig_celebration_overlay.dart';
import 'package:snap_circuit/features/celebrations/sig_discovery_lab.dart';
import 'package:snap_circuit/features/gameplay/player_controller.dart';
import 'package:snap_circuit/features/settings/preferences_controller.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/milestones/milestone.dart';
import 'package:snap_circuit/game/progression/device_roster.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/progress_state.dart';
import 'package:snap_circuit/game/save/save_codec.dart';
import 'package:snap_circuit/game/state/session_phase.dart';
import 'package:snap_circuit/services/audio/sig_feedback.dart';
import 'package:snap_circuit/services/content/campaign_loader.dart';

import '../../helpers/fake_settings_storage.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/real_fonts.dart';
import '../../helpers/sig_app.dart';
import '../../services/fake_save_store.dart';

/// A player on [unlocked] who cleared every level before it.
FakeSaveStore _saves(
  WidgetTester tester, {
  required int unlocked,
  Set<String> celebrated = const {},
}) {
  final fresh = PlayerState.initial(EconomyConfig.standard, nowMs: testNowMs);
  final ids = [for (var n = 1; n < unlocked; n++) 'c${'$n'.padLeft(3, '0')}'];
  final state = fresh.copyWith(
    progress: ProgressState(
      unlockedLevel: unlocked,
      bestStars: {for (final id in ids) id: 2},
    ),
    celebrated: celebrated,
  );
  return FakeSaveStore()..primary = SaveCodec.encodeText(state);
}

Future<void> _winCurrentLevel(WidgetTester tester) async {
  final c = container(tester);
  final campaign = c.read(campaignProvider).value!;
  final witness = campaign.byId(active(tester).levelId)!.solution.board;
  bool playing() => player(tester).active?.phase is Playing;
  for (final pos in witness.positions) {
    while (playing() &&
        active(tester).puzzle.board.tileAt(pos).ports !=
            witness.tileAt(pos).ports) {
      c.read(playerControllerProvider.notifier).play((s) => s.rotate(pos));
      await tester.pump(const Duration(milliseconds: 16));
    }
  }
}

List<Object?> _savedCelebrated(FakeSaveStore saves) =>
    (jsonDecode(saves.primary!) as Map<String, Object?>)['celebrated']!
        as List<Object?>;

void main() {
  setUpAll(loadRealFonts);

  testWidgets('clearing a milestone level celebrates the device, then the '
      'sector, once, after the victory', (tester) async {
    final saves = _saves(tester, unlocked: 10);
    await bootToGame(tester, saves: saves);
    expect(active(tester).levelId, 'c010');
    await _winCurrentLevel(tester);
    // Never during play: nothing until the victory sequence is done.
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(SigCelebrationOverlay), findsNothing);
    await pumpFrames(tester, total: const Duration(seconds: 6));

    expect(find.byType(SigCelebrationOverlay), findsOneWidget);
    expect(find.text('NEW DEVICE DISCOVERED'), findsOneWidget);
    expect(find.text('BASIC LAMP'), findsOneWidget);
    expect(find.text('1 OF 2'), findsOneWidget);
    // Recorded before it is shown: an interrupted celebration never
    // comes back.
    expect(_savedCelebrated(saves), ['device:lamp', 'sector:1']);

    // A tap skips the reveal; then CONTINUE moves to the sector. A new
    // device is discovered in the lab, full screen (Phase 18C).
    await tester.tap(find.byType(SigDiscoveryLab));
    await tester.pump();
    expect(find.text('DEVICE COLLECTION · 1 / 10'), findsOneWidget);
    await tester.tap(find.text('CONTINUE'));
    await pumpFrames(tester, total: const Duration(seconds: 3));
    // Phase 18B: levels 1–100 are World 1 · Sector 1; its ten named
    // units are checkpoints.
    expect(find.text('CHECKPOINT REACHED'), findsOneWidget);
    expect(find.text('RELAY YARD'), findsOneWidget);
    expect(
      find.text('SECTOR 1 · CHECKPOINT 2 OF 10 · LEVELS 11–20'),
      findsOneWidget,
    );
    await tester.tap(find.text('CONTINUE'));
    await pumpFrames(tester, total: const Duration(seconds: 1));
    expect(find.byType(SigCelebrationOverlay), findsNothing);
    expect(find.text('NEXT LEVEL'), findsOneWidget, reason: 'victory stays');

    // Replaying the milestone level never celebrates again.
    await tester.tap(find.text('NEXT LEVEL'));
    await pumpFrames(tester, total: const Duration(seconds: 2));
    expect(find.byType(SigCelebrationOverlay), findsNothing);
    expect(active(tester).levelId, 'c011');
    expect(player(tester).celebrated, {'device:lamp', 'sector:1'});
  });

  testWidgets('a pending celebration shows on Home; View Collection opens '
      'the devices', (tester) async {
    final saves = _saves(tester, unlocked: 11);
    await bootToMenu(tester, saves: saves, celebrateSeeded: true);
    await pumpFrames(tester, total: const Duration(seconds: 4));
    expect(find.text('NEW DEVICE DISCOVERED'), findsOneWidget);
    await tester.tap(find.text('VIEW COLLECTION'));
    await pumpFrames(tester, total: const Duration(seconds: 2));
    expect(find.byType(SigCelebrationOverlay), findsNothing);
    expect(container(tester).read(hubTabProvider), SigHubTab.devices);
    expect(player(tester).celebrated, containsAll(['device:lamp', 'sector:1']));
  });

  testWidgets('with reduced motion each card is shown complete at once', (
    tester,
  ) async {
    final saves = _saves(tester, unlocked: 11);
    await bootToMenu(
      tester,
      saves: saves,
      celebrateSeeded: true,
      storage: FakeSettingsStorage({
        PreferencesController.reducedMotionKey: 'true',
      }),
    );
    await pumpFrames(tester, total: const Duration(seconds: 3));
    expect(find.text('DEVICE COLLECTION · 1 / 10'), findsOneWidget);
    await tester.tap(find.text('CONTINUE'));
    await tester.pump();
    expect(find.text('CHECKPOINT REACHED'), findsOneWidget);
    await tester.tap(find.text('CONTINUE'));
    await pumpFrames(tester);
    expect(find.byType(SigCelebrationOverlay), findsNothing);
  });

  testWidgets('players who already saw their milestones get no popups', (
    tester,
  ) async {
    await bootToMenu(
      tester,
      saves: _saves(
        tester,
        unlocked: 11,
        celebrated: {'device:lamp', 'sector:1'},
      ),
      celebrateSeeded: true,
    );
    await pumpFrames(tester, total: const Duration(seconds: 3));
    expect(find.byType(SigCelebrationOverlay), findsNothing);
  });

  test('the reveal keeps its beats in order', () {
    expect(CelebrationTimeline.lit(CelebrationTimeline.ignite - 0.01), 0);
    expect(CelebrationTimeline.lit(1), 1);
    expect(CelebrationTimeline.charge(0.3), inExclusiveRange(0, 1));
    expect(CelebrationTimeline.flash(0.2), 0);
    expect(CelebrationTimeline.flash(0.56), greaterThan(0));
    expect(CelebrationTimeline.buttons(0.5), 0);
    expect(CelebrationTimeline.buttons(1), 1);
    expect(CelebrationTimeline.bar(1), 1);
  });

  final all = <Milestone>[
    const DeviceMilestone(
      device: DeviceModel.neonLamp,
      collected: 5,
      total: 10,
    ),
    const SectorMilestone(
      sector: 5,
      sectors: 10,
      firstLevel: 51,
      lastLevel: 60,
      featured: DeviceModel.industrialFan,
    ),
    const EventMilestoneReached(
      eventId: 'reactor-20440',
      title: 'Power Reactor',
    ),
    const ZoneMilestone(sector: 7, featured: DeviceModel.teslaCoil),
    const WorldMilestone(world: 1, worlds: 20),
    const CampaignMilestone(levels: 100, stars: 240),
  ];
  for (final dark in [false, true]) {
    final p = SignaturePalette.forBrightness(
      dark ? Brightness.dark : Brightness.light,
    );
    for (final size in const [Size(320, 640), Size(412, 915)]) {
      testWidgets('every celebration fits ${size.width}x${size.height} '
          '${dark ? 'dark' : 'light'}', (tester) async {
        tester.view
          ..physicalSize = size
          ..devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await loadRealFonts();
        final exits = <CelebrationExit>[];
        await tester.pumpWidget(
          MaterialApp(
            home: SigCelebrationOverlay(
              palette: p,
              milestones: all,
              still: false,
              feedback: const SigFeedbackSilent(),
              onExit: exits.add,
            ),
          ),
        );
        for (var i = 0; i < all.length; i++) {
          // Mid-animation and finished, then on to the next card.
          await tester.pump(const Duration(milliseconds: 1300));
          expect(tester.takeException(), isNull);
          // Sector and world scenes reveal for longer (Phase 18D), the
          // campaign finale longest (4.2 s, Phase 18E).
          await tester.pump(const Duration(milliseconds: 2900));
          expect(tester.takeException(), isNull);
          await tester.tap(
            find.textContaining(
              RegExp(r'^(CONTINUE|ENTER (SECTOR|WORLD) \d+)$'),
            ),
          );
          await tester.pump();
        }
        expect(exits, [CelebrationExit.continued]);
      });
    }
  }
}
