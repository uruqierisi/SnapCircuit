import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snap_circuit/app/shell/sig_navigation.dart';
import 'package:snap_circuit/features/gameplay/player_controller.dart';
import 'package:snap_circuit/features/settings/feedback_provider.dart';
import 'package:snap_circuit/features/store/sig_confirm_sheet.dart';
import 'package:snap_circuit/features/store/sig_store.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/player_store.dart';
import 'package:snap_circuit/services/audio/sig_feedback.dart';
import 'package:snap_circuit/shared/signature/booster_label.dart';

/// The Store destination bound to the real save. Every purchase is
/// confirmed first, then saved before the UI shows it (D-059).
class SigStoreScreen extends ConsumerWidget {
  const SigStoreScreen({super.key});

  static SigStoreData dataOf(
    PlayerState player,
    EconomyConfig config,
    int now,
  ) {
    final lives = player.refreshLives(config, nowMs: now).lives.count;
    return (
      coins: player.wallet.balance,
      lives: lives,
      maxLives: config.maxLives,
      refillCost: config.refillLivesCost,
      offers: [
        for (final pack in config.storePacks)
          (
            pack: pack,
            owned: player.inventory.count(pack.booster),
            unlockLevel: config.boosterUnlockLevels[pack.booster] ?? 1,
            availability: player.packAvailability(pack, config),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = SigNavigation.paletteOf(context);
    final player = ref.watch(playerControllerProvider).value?.player;
    if (player == null) return ColoredBox(color: p.backgroundTop);
    final config = ref.read(economyConfigProvider);
    final data = dataOf(player, config, ref.read(clockProvider)());

    Future<void> confirm(
      String title,
      int price,
      PlayerOutcome Function(PlayerState, EconomyConfig, int) buy,
      String done,
    ) async {
      ref.read(feedbackProvider).play(SigSound.ui);
      final ok = await showModalBottomSheet<bool>(
        context: context,
        backgroundColor: Colors.transparent,
        barrierColor: p.scrim,
        builder: (sheet) => SigConfirmSheet(
          palette: p,
          title: title,
          price: price,
          balance: data.coins,
          onConfirm: () => Navigator.of(sheet).pop(true),
          onCancel: () => Navigator.of(sheet).pop(false),
        ),
      );
      if (ok != true || !context.mounted) return;
      final outcome = await ref
          .read(playerControllerProvider.notifier)
          .command((player, _, config, now) => buy(player, config, now));
      if (!context.mounted) return;
      final bought = outcome is PlayerUpdated;
      ref
          .read(feedbackProvider)
          .play(bought ? SigSound.coin : SigSound.invalid);
      ScaffoldMessenger.maybeOf(context)
        ?..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(bought ? done : 'Nothing was charged.')),
        );
    }

    return SigStore(
      palette: p,
      data: data,
      onBuy: (pack) => unawaited(
        confirm(
          '${pack.count} × ${pack.booster.label}',
          pack.price,
          (player, config, now) => player.buyPack(pack, config, nowMs: now),
          '${pack.count} × ${pack.booster.label} added to your boosters.',
        ),
      ),
      onRefill: () => unawaited(
        confirm(
          'Refill lives',
          config.refillLivesCost,
          (player, config, now) => player.refillLives(config, nowMs: now),
          'Lives refilled.',
        ),
      ),
    );
  }
}
