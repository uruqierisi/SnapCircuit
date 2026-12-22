import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/energy/energy_kind.dart';
import 'package:snap_circuit/game/events/event_config.dart';
import 'package:snap_circuit/game/progression/player_celebrations.dart';
import 'package:snap_circuit/game/progression/world_power.dart';
import 'package:snap_circuit/game/save/save_codec.dart';
import 'package:snap_circuit/qa/qa_main.dart';
import 'package:snap_circuit/qa/qa_presets.dart';

import '../helpers/pump_app.dart';

/// Phase 18F §24: the QA build's starting points.
void main() {
  const now = 1767225600000;
  // Host tests bundle the first 100 levels; later presets are checked
  // as JSON (the device campaign has them all).
  final campaign = bundledCampaign();

  test('every preset builds a save that round-trips through the codec', () {
    for (final p in QaPreset.all) {
      final state = p.build(now);
      final text = SaveCodec.encodeText(state);
      if (state.progress.unlockedLevel > campaign.levels.length) continue;
      final back = SaveCodec.decodeText(text, campaign).state;
      expect(SaveCodec.encodeText(back), text, reason: p.title);
    }
  });

  test('the presets cover every identity, streak stage and milestone', () {
    String titles(String group) => QaPreset.all
        .where((p) => p.group == group)
        .map((p) => p.title)
        .join('|');
    for (final kind in EnergyKind.values) {
      expect(titles('Energy identities'), contains(kind.label));
    }
    expect(
      QaPreset.all.where((p) => p.group == 'Living World'),
      hasLength(WorldPower.milestones.length),
    );
    final streaks = QaPreset.all
        .where((p) => p.group == 'OVERCHARGE streak')
        .map((p) => p.build(now).overcharge.stage)
        .toSet();
    expect(streaks, containsAll([0, 2, 4, 5]));
  });

  test('a seeded player starts at the level, every earlier one paid', () {
    final s = QaPreset.at(21, now, streak: 3);
    expect(s.progress.unlockedLevel, 21);
    expect(s.progress.rewardedStars, hasLength(20));
    expect(s.overcharge.streak, 3);
    expect(s.wallet.balance, QaPreset.coins);
  });

  test('a seeded player opens on Home, not on a queue of old milestones', () {
    final seeded = QaPreset.at(51, now);
    final before = seeded.pendingCelebrations(campaign, EventConfig.standard);
    expect(before.length, greaterThan(5), reason: 'devices and sectors');
    final ready = QaPreset.presented(seeded, campaign);
    expect(ready.pendingCelebrations(campaign, EventConfig.standard), isEmpty);
    expect(ready.progress, seeded.progress);
    expect(ready.wallet, seeded.wallet);
    final fresh = QaPreset.all.first.build(now);
    expect(QaPreset.presented(fresh, campaign).celebrated, isEmpty);
  });

  testWidgets('the launcher lists the presets and continues on request', (
    tester,
  ) async {
    Object? chosen = 'none';
    await tester.pumpWidget(
      MaterialApp(
        home: QaLauncher(hasSave: true, onChoose: (p) async => chosen = p),
      ),
    );
    expect(find.text('SNAP CIRCUIT · QA build'), findsOneWidget);
    await tester.tap(find.text('Continue the current QA save'));
    expect(chosen, isNull);
    await tester.tap(find.text('Fresh player (empty save)'));
    expect((chosen as QaPreset?)?.group, 'Player');
  });
}
