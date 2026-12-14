import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snap_circuit/app/shell/sig_navigation.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/features/cosmetics/sig_cosmetic_preview.dart';
import 'package:snap_circuit/features/cosmetics/sig_look_sheet.dart';
import 'package:snap_circuit/features/cosmetics/sig_look_unlocked.dart';
import 'package:snap_circuit/features/cosmetics/sig_looks.dart';
import 'package:snap_circuit/features/gameplay/player_controller.dart';
import 'package:snap_circuit/features/settings/feedback_provider.dart';
import 'package:snap_circuit/features/store/sig_confirm_sheet.dart';
import 'package:snap_circuit/game/cosmetics/cosmetic_catalog.dart';
import 'package:snap_circuit/game/progression/player_cosmetics.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/services/audio/sig_feedback.dart';

/// The Looks shop route bound to the real save (Phase 17.9, D-073).
/// Every purchase is confirmed, then saved before the UI shows it; one
/// action runs at a time, so a double tap can never buy twice.
class SigLooksScreen extends ConsumerStatefulWidget {
  const SigLooksScreen({this.initial = CosmeticCategory.board, super.key});

  final CosmeticCategory initial;

  @override
  ConsumerState<SigLooksScreen> createState() => _SigLooksScreenState();
}

class _SigLooksScreenState extends ConsumerState<SigLooksScreen> {
  late CosmeticCategory _tab = widget.initial;
  bool _busy = false;

  SigFeedback get _feedback => ref.read(feedbackProvider);

  @override
  Widget build(BuildContext context) {
    final p = SigNavigation.paletteOf(context);
    final player = ref.watch(playerControllerProvider).value?.player;
    return Scaffold(
      backgroundColor: p.backgroundTop,
      body: player == null
          ? const SizedBox.shrink()
          : SigLooks(
              palette: p,
              coins: player.wallet.balance,
              tab: _tab,
              entries: [
                for (final item in CosmeticCatalog.all)
                  (item: item, status: player.cosmeticStatus(item)),
              ],
              onTab: (c) {
                if (c == _tab) return;
                _feedback.play(SigSound.ui);
                setState(() => _tab = c);
              },
              onOpen: (item) => unawaited(_open(p, item)),
              onBack: () => Navigator.of(context).maybePop(),
            ),
    );
  }

  Future<void> _open(SignaturePalette p, CosmeticItem item) async {
    if (_busy) return;
    final player = ref.read(playerControllerProvider).value?.player;
    if (player == null) return;
    _feedback.play(SigSound.ui);
    final action = await showModalBottomSheet<SigLookAction>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: p.scrim,
      builder: (sheet) => SigLookSheet(
        palette: p,
        item: item,
        status: player.cosmeticStatus(item),
        coins: player.wallet.balance,
        onAction: (a) => Navigator.of(sheet).pop(a),
      ),
    );
    if (action == null || !mounted) return;
    setState(() => _busy = true);
    try {
      switch (action) {
        case SigLookAction.buy:
          await _buy(p, item, player.wallet.balance);
        case SigLookAction.equip:
          await _command((s) => s.equipCosmetic(item), SigSound.snap);
        case SigLookAction.unequip:
          await _command((s) => s.unequipCosmetic(item.category), SigSound.ui);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool> _command(
    PlayerOutcome Function(PlayerState) change,
    SigSound sound,
  ) async {
    final outcome = await ref
        .read(playerControllerProvider.notifier)
        .command((player, _, _, _) => change(player));
    final ok = outcome is PlayerUpdated;
    _feedback.play(ok ? sound : SigSound.invalid);
    return ok;
  }

  Future<void> _buy(SignaturePalette p, CosmeticItem item, int balance) async {
    final ok = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: p.scrim,
      builder: (sheet) => SigConfirmSheet(
        palette: p,
        title: item.name,
        detail: '${SigLookSheet.describe(item)} Equipped at once.',
        art: SizedBox.square(
          dimension: 56,
          child: SigCosmeticPreview(palette: p, item: item, t: 0.6),
        ),
        price: item.price,
        balance: balance,
        onConfirm: () => Navigator.of(sheet).pop(true),
        onCancel: () => Navigator.of(sheet).pop(false),
      ),
    );
    if (ok != true || !mounted) return;
    final outcome = await ref
        .read(playerControllerProvider.notifier)
        .command((player, _, _, now) => player.buyCosmetic(item, nowMs: now));
    if (!mounted) return;
    if (outcome is! PlayerUpdated) {
      _feedback.play(SigSound.invalid);
      ScaffoldMessenger.maybeOf(context)
        ?..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Nothing was charged.')));
      return;
    }
    _feedback
      ..play(SigSound.coin)
      ..play(SigSound.victory);
    await showGeneralDialog<void>(
      context: context,
      barrierColor: Colors.transparent,
      barrierDismissible: false,
      pageBuilder: (dialog, _, _) => Material(
        type: MaterialType.transparency,
        child: SigLookUnlocked(
          palette: p,
          item: item,
          onDone: () => Navigator.of(dialog).pop(),
        ),
      ),
    );
  }
}
