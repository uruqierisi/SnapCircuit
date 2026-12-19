import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/game/levels/level_prestige.dart';
import 'package:snap_circuit/game/progression/device_roster.dart';
import 'package:snap_circuit/shared/signature/sig_device_strip.dart';
import 'package:snap_circuit/shared/signature/sig_device_strip_plan.dart';
import 'package:snap_circuit/shared/signature/sig_failure.dart';
import 'package:snap_circuit/shared/signature/sig_hud.dart';
import 'package:snap_circuit/shared/signature/sig_victory.dart';

import '../../helpers/real_fonts.dart';

/// Phase 18B: the fourth device of L268 / L269 was cut by MOVES at
/// victory, and five- or six-device wins showed fewer devices. Every icon
/// must now render whole, inside its row, clear of MOVES and the reward,
/// and every device must be drawn or counted (+N / ×n).
void main() {
  setUpAll(loadRealFonts);

  const roster = [
    DeviceModel.lamp,
    DeviceModel.robot,
    DeviceModel.fan,
    DeviceModel.battery,
    DeviceModel.neonLamp,
    DeviceModel.industrialFan,
    DeviceModel.powerCell,
    DeviceModel.generator,
  ];

  List<SigGoal> goals(int n, {bool repeat = false, bool powered = true}) => [
    for (var i = 0; i < n; i++)
      (
        device: repeat ? DeviceModel.lamp : roster[i % roster.length],
        channel: 0,
        powered: powered,
      ),
  ];

  group('SigDeviceStripPlan', () {
    test('keeps the preferred size when everything fits', () {
      final plan = SigDeviceStripPlan.fit(
        keys: [1, 2, 3],
        maxWidth: 400,
        preferred: 54,
        minimum: 36,
      );
      expect(plan.box, 54);
      expect(plan.groups, hasLength(3));
      expect(plan.hidden, 0);
    });

    test('shrinks to fit before grouping', () {
      final plan = SigDeviceStripPlan.fit(
        keys: [1, 2, 3, 4],
        maxWidth: 180,
        preferred: 54,
        minimum: 36,
        gap: 2,
      );
      expect(plan.groups, hasLength(4));
      expect(plan.widthWith(2), lessThanOrEqualTo(180));
      expect(plan.box, greaterThanOrEqualTo(36));
    });

    test('groups identical devices before hiding any', () {
      final plan = SigDeviceStripPlan.fit(
        keys: [1, 1, 1, 1, 1, 2],
        maxWidth: 120,
        preferred: 54,
        minimum: 36,
      );
      expect(plan.groups.map((g) => g.count), [5, 1]);
      expect(plan.hidden, 0);
    });

    test('counts what cannot be drawn, never drops it', () {
      for (var n = 1; n <= 12; n++) {
        for (final w in [60.0, 100.0, 150.0, 220.0]) {
          final plan = SigDeviceStripPlan.fit(
            keys: List.generate(n, (i) => i),
            maxWidth: w,
            preferred: 54,
            minimum: 36,
            gap: 2,
          );
          final drawn = plan.groups.fold<int>(0, (s, g) => s + g.count);
          expect(drawn + plan.hidden, n, reason: 'n=$n w=$w');
          expect(plan.box, greaterThanOrEqualTo(36));
          if (plan.groups.isNotEmpty) {
            expect(plan.widthWith(2), lessThanOrEqualTo(w + 0.01));
          }
        }
      }
    });
  });

  Finder iconFinder() => find.byWidgetPredicate(
    (w) => switch (w.key) {
      ValueKey<String>(:final value) => value.startsWith(
        SigDeviceStrip.iconKeyPrefix,
      ),
      _ => false,
    },
  );

  Future<void> sized(WidgetTester tester, double width) async {
    tester.view.physicalSize = Size(width * 3, 860 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
  }

  void expectWhole(WidgetTester tester, Rect row, {Rect? clearOf}) {
    final icons = iconFinder();
    for (var i = 0; i < icons.evaluate().length; i++) {
      final r = tester.getRect(icons.at(i));
      expect(r.left, greaterThanOrEqualTo(row.left - 0.5));
      expect(r.right, lessThanOrEqualTo(row.right + 0.5));
      expect(r.width, greaterThanOrEqualTo(32));
      if (clearOf != null) {
        expect(r.overlaps(clearOf), isFalse, reason: '$r overlaps $clearOf');
      }
    }
  }

  int accounted(WidgetTester tester) {
    final icons = iconFinder();
    var n = 0;
    for (var i = 0; i < icons.evaluate().length; i++) {
      final count = find.descendant(
        of: icons.at(i),
        matching: find.textContaining('×'),
      );
      n += count.evaluate().isEmpty
          ? 1
          : int.parse(
              tester.widget<Text>(count.first).data!.replaceAll('×', ''),
            );
    }
    final more = find.byKey(const ValueKey('sig-device-strip-more'));
    if (more.evaluate().isNotEmpty) {
      final t = tester.widget<Text>(
        find.descendant(of: more, matching: find.byType(Text)),
      );
      n += int.parse(t.data!.replaceAll('+', ''));
    }
    return n;
  }

  for (final p in const [SignaturePalette.light, SignaturePalette.darkMode]) {
    final theme = p.dark ? 'dark' : 'light';
    for (final width in const [320.0, 360.0, 375.0, 390.0, 412.0, 430.0]) {
      for (final n in const [1, 2, 3, 4, 5, 6, 8]) {
        for (final repeat in const [false, true]) {
          final name =
              '$n ${repeat ? 'repeated ' : ''}devices at ${width.toInt()} dp '
              '($theme)';
          testWidgets('victory row: $name are whole and clear of MOVES', (
            tester,
          ) async {
            await sized(tester, width);
            await tester.pumpWidget(
              MaterialApp(
                home: Scaffold(
                  body: Align(
                    alignment: Alignment.bottomCenter,
                    child: SigVictory(
                      palette: p,
                      t: 1,
                      level: 268,
                      stars: 3,
                      movesUsed: 19,
                      moveBudget: 22,
                      goals: goals(n, repeat: repeat),
                      reward: 1240,
                      time: 1,
                      prestige: LevelPrestige.hard,
                    ),
                  ),
                ),
              ),
            );
            final moves = tester.getRect(find.text('MOVES'));
            final value = tester.getRect(find.text('19 / 22'));
            final panel = tester.getRect(find.byType(SigVictory));
            expectWhole(
              tester,
              Rect.fromLTRB(panel.left, 0, moves.left, 2000),
              clearOf: value.expandToInclude(moves),
            );
            expect(accounted(tester), n);
            expect(tester.takeException(), isNull);
          });
        }
      }

      testWidgets('HUD objective keeps 6 devices and ticks whole at '
          '${width.toInt()} dp ($theme)', (tester) async {
        await sized(tester, width);
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SigHud(
                palette: p,
                data: SigHudData(
                  level: 269,
                  lives: 5,
                  coins: 123456,
                  movesLeft: 24,
                  moveBudget: 24,
                  goals: goals(6),
                ),
              ),
            ),
          ),
        );
        final hud = tester.getRect(find.byType(SigHud));
        expectWhole(tester, hud.deflate(14));
        expect(accounted(tester), 6);
        expect(tester.takeException(), isNull);
      });

      testWidgets('Out of Moves shows every device at ${width.toInt()} dp '
          '($theme)', (tester) async {
        await sized(tester, width);
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Align(
                alignment: Alignment.bottomCenter,
                child: SigFailure(
                  palette: p,
                  t: 1,
                  goals: goals(8, powered: false),
                  lives: 3,
                  time: 0,
                  still: true,
                ),
              ),
            ),
          ),
        );
        final panel = tester.getRect(find.byType(SigFailure));
        expectWhole(tester, panel.deflate(20));
        expect(accounted(tester), 8);
        expect(tester.takeException(), isNull);
      });
    }
  }

  test('SigDeviceStrip groups by device, channel and power', () {
    const a = (device: DeviceModel.lamp, channel: 0, powered: true);
    const b = (device: DeviceModel.lamp, channel: 1, powered: true);
    expect(SigDeviceStrip.keyOf(a) == SigDeviceStrip.keyOf(a), isTrue);
    expect(SigDeviceStrip.keyOf(a) == SigDeviceStrip.keyOf(b), isFalse);
  });
}
