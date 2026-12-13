import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:snap_circuit/app/shell/progress_provider.dart';
import 'package:snap_circuit/app/shell/sig_navigation.dart';
import 'package:snap_circuit/features/gameplay/player_controller.dart';
import 'package:snap_circuit/features/menu/sig_menus.dart';
import 'package:snap_circuit/game/board/board_scene.dart';
import 'package:snap_circuit/game/levels/campaign.dart';
import 'package:snap_circuit/game/progression/progress_view.dart';
import 'package:snap_circuit/services/content/campaign_loader.dart';

/// The main menu bound to the real save: progress, lives and coins.
class SigHomeScreen extends ConsumerWidget {
  const SigHomeScreen({super.key});

  /// Level whose solved board is the menu hero once it is completed;
  /// before that, Level 1's (already taught), so nothing is spoiled.
  static const int heroLevel = 5;

  static BoardScene heroFor(Campaign campaign, ProgressView progress) {
    final number = progress.isCompleted(heroLevel) ? heroLevel : 1;
    final level = campaign.byNumber(number) ?? campaign.levels.first;
    return PuzzleScene(level.puzzle.withBoard(level.solution.board));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = SigNavigation.paletteOf(context);
    final progress = ref.watch(progressViewProvider);
    final campaign = ref.watch(campaignProvider).value;
    final player = ref.watch(playerControllerProvider).value?.player;
    final level = ref.watch(playLevelProvider);
    if (progress == null || campaign == null || player == null) {
      return Scaffold(backgroundColor: p.backgroundTop);
    }
    final config = ref.read(economyConfigProvider);
    final lives = player.lives.refresh(
      nowMs: ref.read(clockProvider)(),
      max: config.maxLives,
      regen: config.lifeRegen,
    );
    return Scaffold(
      backgroundColor: p.backgroundTop,
      body: SigMainMenu(
        palette: p,
        hero: heroFor(campaign, progress),
        data: (
          progress: progress,
          lives: lives.count,
          coins: player.wallet.balance,
          level: level ?? progress.current,
        ),
        onPlay: level == null
            ? null
            : () => unawaited(SigNavigation.play(context, ref, level)),
        onMap: () => unawaited(SigNavigation.map(context, ref)),
        onDevices: () => unawaited(SigNavigation.devices(context, ref)),
        onSettings: () => unawaited(SigNavigation.settings(context, ref)),
      ),
    );
  }
}
