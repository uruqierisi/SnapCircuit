import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/art/art_rasters.dart';
import 'package:snap_circuit/app/shell/hub_tab.dart';
import 'package:snap_circuit/features/menu/sig_home_screen.dart';
import 'package:snap_circuit/features/settings/theme_mode_controller.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/economy/lives_state.dart';
import 'package:snap_circuit/game/levels/campaign.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/progress_state.dart';
import 'package:snap_circuit/game/save/save_codec.dart';
import 'package:snap_circuit/game/state/game_session.dart';
import 'package:snap_circuit/services/content/campaign_loader.dart';
import 'package:snap_circuit/shared/signature/sig_boosters.dart';
import 'package:snap_circuit/shared/signature/sig_failure.dart';
import 'package:snap_circuit/shared/signature/sig_hud.dart';
import 'package:snap_circuit/shared/signature/sig_victory.dart';

import '../../helpers/fake_settings_storage.dart';
import '../../helpers/full_campaign.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/real_fonts.dart';
import '../../helpers/sig_app.dart';
import '../../services/fake_save_store.dart';

/// Phase 18F.1 §17: the real app on real campaign levels, not a level-100
/// stand-in. Level 1 (3 × 3, the first board), 190 (7 × 7 with six
/// devices, the densest board of the campaign), 420 and 10000 (the last
/// level), on six phones, text scale 1.0 and 1.3, both themes, with a
/// status bar and a gesture-navigation inset. Nothing may overflow, the
/// board and every control must sit on screen, and the victory and Out
/// of Moves panels must keep their actions reachable. With
/// `--dart-define=RESP_OUT=<dir>` each screen is written as a PNG.
void main() {
  const out = String.fromEnvironment('RESP_OUT');
  setUpAll(loadRealFonts);

  const phones = [
    Size(320, 568),
    Size(360, 640), // short
    Size(360, 740),
    Size(390, 844),
    Size(412, 915),
    Size(412, 1000), // tall
  ];
  const insets = FakeViewPadding(top: 32, bottom: 24);

  String id(int n) => 'c${'$n'.padLeft(3, '0')}';

  FakeSaveStore at(int level) {
    final fresh = PlayerState.initial(EconomyConfig.standard, nowMs: testNowMs);
    // Stars on a sample of earlier levels: enough history, small save.
    return FakeSaveStore()
      ..primary = SaveCodec.encodeText(
        fresh.copyWith(
          progress: ProgressState(
            unlockedLevel: level,
            bestStars: {
              for (var n = 1; n < level; n += level > 500 ? 97 : 1) id(n): 2,
            },
          ),
          lives: LivesState(count: 5, regenAnchorMs: testNowMs),
        ),
      );
  }

  Future<void> boot(
    WidgetTester tester,
    int level,
    Size size, {
    required bool dark,
    required double scale,
  }) async {
    await tester.runAsync(loadArtRasters);
    addTearDown(deviceRasters.reset);
    addTearDown(crateRasters.reset);
    addTearDown(boosterRasters.reset);
    addTearDown(worldRasters.reset);
    addTearDown(trophyRasters.reset);
    addTearDown(iconRasters.reset);
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    tester.view
      ..padding = insets
      ..viewPadding = insets;
    final full = await fullCampaignBase();
    await bootToGame(
      tester,
      size: size,
      campaign: full,
      extra: fullCampaignOverrides(),
      saves: at(level),
      storage: FakeSettingsStorage({
        ThemeModeController.storageKey: dark ? 'dark' : 'light',
      }),
    );
    await pumpUntil(tester, gameFinder(), limit: const Duration(seconds: 8));
    await pumpFrames(tester, total: const Duration(milliseconds: 900));
  }

  /// [finder]'s first match lies inside the screen minus the insets.
  void onScreen(WidgetTester tester, Finder finder, Size size, String what) {
    expect(finder, findsWidgets, reason: what);
    final r = tester.getRect(finder.first);
    final safe = Rect.fromLTRB(
      0,
      insets.top,
      size.width,
      size.height - insets.bottom,
    );
    expect(
      r.left >= -0.5 &&
          r.right <= safe.right + 0.5 &&
          r.top >= safe.top - 0.5 &&
          r.bottom <= safe.bottom + 0.5,
      isTrue,
      reason: '$what at $r outside $safe',
    );
  }

  Future<void> shoot(WidgetTester tester, String name) async {
    if (out.isEmpty) return;
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byType(RepaintBoundary).first,
    );
    await tester.runAsync(() async {
      final img = await boundary.toImage();
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      img.dispose();
      final file = File('$out/$name.png')..createSync(recursive: true);
      await file.writeAsBytes(png!.buffer.asUint8List());
    });
  }

  Campaign campaign(WidgetTester tester) =>
      container(tester).read(campaignProvider).requireValue;

  List<GridPosition> solution(WidgetTester tester, GameSession s) {
    final level = campaign(tester).byId(s.levelId);
    if (level == null) throw StateError('unknown level ${s.levelId}');
    return [
      for (final p in s.puzzle.board.positions)
        ...List.filled(
          s.puzzle.board
                  .tileAt(p)
                  .turnsToReach(level.solution.board.tileAt(p).ports) ??
              0,
          p,
        ),
    ];
  }

  String tag(int level, Size size, bool dark, double scale) =>
      'l${level}_${size.width.toInt()}x${size.height.toInt()}_'
      '${dark ? 'dark' : 'light'}_x$scale';

  for (final level in const [1, 190, 420, 10000]) {
    for (final size in phones) {
      for (final scale in const [1.0, 1.3]) {
        final dark = (level + size.width.toInt() + (scale * 10).round()).isOdd;
        testWidgets('gameplay ${tag(level, size, dark, scale)}', (
          tester,
        ) async {
          await boot(tester, level, size, dark: dark, scale: scale);
          expect(tester.takeException(), isNull);
          expect(active(tester).levelId, id(level));
          onScreen(tester, gameFinder(), size, 'board');
          onScreen(tester, find.byType(SigHud), size, 'HUD');
          onScreen(tester, find.byType(SigToolbar), size, 'booster toolbar');
          await shoot(tester, 'play_${tag(level, size, dark, scale)}');
        });
      }
    }
  }

  // Results on the densest and the last level, smallest and largest
  // phones, large text, both themes.
  for (final level in const [190, 10000]) {
    for (final size in const [Size(320, 568), Size(360, 640), Size(412, 915)]) {
      for (final dark in const [false, true]) {
        testWidgets('victory ${tag(level, size, dark, 1.3)}', (tester) async {
          await boot(tester, level, size, dark: dark, scale: 1.3);
          for (final cell in solution(tester, active(tester))) {
            await tapCell(tester, cell);
          }
          await pumpUntil(
            tester,
            find.byType(SigVictory),
            limit: const Duration(seconds: 6),
          );
          await pumpFrames(tester, total: const Duration(seconds: 6));
          await shoot(tester, 'victory_${tag(level, size, dark, 1.3)}');
          expect(tester.takeException(), isNull);
          // The last level of the campaign ends with DONE.
          final action = level == 10000 ? 'DONE' : 'NEXT LEVEL';
          onScreen(tester, find.text(action), size, action);
        });

        testWidgets('out of moves ${tag(level, size, dark, 1.3)}', (
          tester,
        ) async {
          await boot(tester, level, size, dark: dark, scale: 1.3);
          final s = active(tester);
          final needed = solution(tester, s).toSet();
          final idle = s.puzzle.board.positions.firstWhere((p) {
            final t = s.puzzle.board.tileAt(p);
            return !t.locked && t.type.period > 1 && !needed.contains(p);
          });
          for (var i = 0; i < s.moveBudget; i++) {
            await tapCell(tester, idle);
          }
          await pumpUntil(tester, find.byType(SigFailure));
          await pumpFrames(tester, total: const Duration(seconds: 3));
          await shoot(tester, 'failure_${tag(level, size, dark, 1.3)}');
          expect(tester.takeException(), isNull);
          onScreen(tester, find.text('RETRY'), size, 'RETRY');
        });
      }
    }
  }

  // Home and Store late in the campaign (world 20 milestones), large text.
  for (final size in phones) {
    for (final dark in const [false, true]) {
      testWidgets('home and store ${tag(10000, size, dark, 1.3)}', (
        tester,
      ) async {
        await tester.runAsync(loadArtRasters);
        addTearDown(deviceRasters.reset);
        addTearDown(worldRasters.reset);
        addTearDown(iconRasters.reset);
        addTearDown(boosterRasters.reset);
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        tester.view
          ..padding = insets
          ..viewPadding = insets;
        final full = await fullCampaignBase();
        await bootToMenu(
          tester,
          size: size,
          campaign: full,
          extra: fullCampaignOverrides(),
          saves: at(10000),
          storage: FakeSettingsStorage({
            ThemeModeController.storageKey: dark ? 'dark' : 'light',
          }),
        );
        await pumpFrames(tester, total: const Duration(seconds: 2));
        expect(tester.takeException(), isNull);
        expect(find.byType(SigHomeScreen), findsOneWidget);
        onScreen(tester, find.textContaining('PLAY'), size, 'PLAY');
        await shoot(tester, 'home_${tag(10000, size, dark, 1.3)}');
        container(tester).read(hubTabProvider.notifier).select(SigHubTab.store);
        await pumpFrames(tester, total: const Duration(seconds: 2));
        expect(tester.takeException(), isNull);
        await shoot(tester, 'store_${tag(10000, size, dark, 1.3)}');
      });
    }
  }
}
