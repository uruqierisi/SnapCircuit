import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/features/progression/sig_map.dart';
import 'package:snap_circuit/features/progression/sig_map_sector.dart';
import 'package:snap_circuit/game/levels/campaign_structure.dart';
import 'package:snap_circuit/game/progression/progress_view.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/real_fonts.dart';

/// The map over the 10,000-level campaign (Phase 16): one 100-level
/// sector at a time, built lazily, never past the player's progress.
void main() {
  setUpAll(loadRealFonts);

  ProgressView at(int current) => ProgressView(
    levels: CampaignStructure.levels,
    unlockedLevel: current,
    stars: [
      for (var n = 1; n <= CampaignStructure.levels; n++)
        n < current ? 1 + n % 3 : 0,
    ],
  );

  Future<(List<int>, List<int>)> pumpMap(
    WidgetTester tester,
    ProgressView progress,
    SignaturePalette palette,
  ) async {
    final opened = <int>[];
    final locked = <int>[];
    tester.view.physicalSize = const Size(393, 851) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        key: UniqueKey(),
        home: Scaffold(
          body: SigLevelMap(
            palette: palette,
            progress: progress,
            still: true,
            onLevel: opened.add,
            onLocked: locked.add,
          ),
        ),
      ),
    );
    await pumpFrames(tester, total: const Duration(milliseconds: 300));
    return (opened, locked);
  }

  for (final (name, palette) in const [
    ('light', SignaturePalette.light),
    ('dark', SignaturePalette.darkMode),
  ]) {
    testWidgets('opens on level 5234 in its world and sector, building only '
        'a few checkpoints ($name)', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpMap(tester, at(5234), palette);
      expect(find.text('WORLD 11 · QUANTUM CIRCUIT CENTER'), findsOneWidget);
      expect(
        find.textContaining('SECTOR 3 · LEVELS 5201–5300'),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('Level 5234, play'), findsOneWidget);
      expect(
        find.byType(SigMapSector).evaluate().length,
        lessThanOrEqualTo(4),
        reason: 'virtualized: never all checkpoints, let alone 1,000',
      );
      expect(tester.takeException(), isNull);
      handle.dispose();
    });
  }

  testWidgets('neighbouring sectors: back is open, ahead is locked', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpMap(tester, at(5234), SignaturePalette.light);
    await tester.tap(find.bySemanticsLabel('Next sector'));
    await pumpFrames(tester, total: const Duration(milliseconds: 200));
    expect(find.textContaining('LEVELS 5201–5300'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Previous sector'));
    await pumpFrames(tester, total: const Duration(milliseconds: 300));
    expect(find.textContaining('LEVELS 5101–5200'), findsOneWidget);
    expect(find.bySemanticsLabel('Back to level 5234'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Back to level 5234'));
    await pumpFrames(tester, total: const Duration(milliseconds: 300));
    expect(find.textContaining('LEVELS 5201–5300'), findsOneWidget);
    expect(find.bySemanticsLabel('Level 5234, play'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('the WORLDS picker shows completion and never opens a locked '
      'sector', (tester) async {
    final handle = tester.ensureSemantics();
    final (opened, locked) = await pumpMap(
      tester,
      at(5234),
      SignaturePalette.light,
    );
    await tester.tap(find.bySemanticsLabel('Choose world and sector'));
    await pumpFrames(tester, total: const Duration(milliseconds: 500));
    expect(find.text('WORLD 11 · QUANTUM CIRCUIT CENTER'), findsWidgets);
    expect(find.bySemanticsLabel('SECTOR 4, locked'), findsWidgets);

    await tester.tap(
      find.bySemanticsLabel(RegExp(r'^SECTOR 1, \d+ percent')).last,
    );
    await pumpFrames(tester, total: const Duration(milliseconds: 500));
    expect(find.textContaining('LEVELS 5001–5100'), findsOneWidget);

    // A level in an open sector opens.
    final level = find.bySemanticsLabel(RegExp(r'^Level 50\d\d, '));
    await tester.tap(level.first);
    await pumpFrames(tester, total: const Duration(milliseconds: 100));
    expect(opened.single, inInclusiveRange(5001, 5100));
    expect(locked, isEmpty);
    handle.dispose();
  });

  testWidgets('the original 100-level map is unchanged (no zone bar)', (
    tester,
  ) async {
    await pumpMap(
      tester,
      ProgressView(
        levels: 100,
        unlockedLevel: 45,
        stars: [for (var n = 1; n <= 100; n++) n < 45 ? 2 : 0],
      ),
      SignaturePalette.light,
    );
    expect(find.text('WORLDS'), findsNothing);
    expect(find.textContaining('NOW AT CHECKPOINT 5'), findsOneWidget);
  });
}
