import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/features/cosmetics/sig_cosmetic_preview.dart';
import 'package:snap_circuit/features/cosmetics/sig_looks.dart';
import 'package:snap_circuit/game/cosmetics/cosmetic_catalog.dart';
import 'package:snap_circuit/game/progression/player_cosmetics.dart';
import 'package:snap_circuit/shared/signature/sig_icons.dart';
import 'package:snap_circuit/shared/signature/sig_ink.dart';
import 'package:snap_circuit/shared/signature/sig_widgets.dart';

/// What the player chose in a look's sheet.
enum SigLookAction { buy, equip, unequip }

/// One look up close (Phase 17.9): a large live preview, what it changes,
/// and the single action that applies (buy, equip, unequip). Locked and
/// unaffordable looks say why, with no pressure copy.
class SigLookSheet extends StatelessWidget {
  const SigLookSheet({
    required this.palette,
    required this.item,
    required this.status,
    required this.coins,
    required this.onAction,
    super.key,
  });

  final SignaturePalette palette;
  final CosmeticItem item;
  final CosmeticStatus status;
  final int coins;
  final ValueChanged<SigLookAction> onAction;

  static String describe(CosmeticItem item) => switch (item.category) {
    CosmeticCategory.frame => 'A ring around your profile badge.',
    CosmeticCategory.palette =>
      'Recolours the energy on the board. The six channel colours and '
          'their symbols stay distinct.',
    CosmeticCategory.board => 'Tile and tray material for every board.',
    CosmeticCategory.victory => 'The style of the CIRCUIT COMPLETE burst.',
    CosmeticCategory.world =>
      'Board frame and backdrop themed on the '
          '${item.device?.label ?? 'world'} of World ${(item.world ?? 0) + 1}.',
  };

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final short = item.price - coins;
    return Container(
      padding: EdgeInsets.fromLTRB(
        22,
        16,
        22,
        18 + MediaQuery.paddingOf(context).bottom,
      ),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(SigRadii.sheet),
        ),
        border: Border(top: BorderSide(color: p.surfaceEdge, width: 2)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            item.category.label.toUpperCase(),
            style: SigType.label.copyWith(color: p.textMuted),
          ),
          Text(item.name, style: SigType.headline.copyWith(color: p.text)),
          const SizedBox(height: 10),
          AspectRatio(
            aspectRatio: 1.6,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(SigRadii.panel),
              child: ColoredBox(
                color: p.surfaceHigh,
                child: SigClock(
                  builder: (context, t) => SigCosmeticPreview(
                    palette: p,
                    item: item,
                    t: MediaQuery.disableAnimationsOf(context) ? 0.6 : t,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(describe(item), style: SigType.body.copyWith(color: p.text)),
          const SizedBox(height: 4),
          Text(
            'Looks only: never changes a puzzle, a move or a reward.',
            style: SigType.label.copyWith(color: p.textMuted),
          ),
          const SizedBox(height: 14),
          switch (status) {
            CosmeticStatus.locked => _Note(
              palette: p,
              text: statusLabel(item, status),
            ),
            CosmeticStatus.available when short > 0 => _Note(
              palette: p,
              text: '${item.price} coins · $short more to go',
            ),
            CosmeticStatus.available => SigButton(
              palette: p,
              label: 'BUY · ${item.price}',
              icon: SigArt(size: 22, draw: (c) => SigIcons.coin(c, p)),
              onPressed: () => onAction(SigLookAction.buy),
            ),
            CosmeticStatus.owned => SigButton(
              palette: p,
              label: 'EQUIP',
              onPressed: () => onAction(SigLookAction.equip),
            ),
            CosmeticStatus.equipped => SigButton.secondary(
              palette: p,
              label: 'UNEQUIP',
              onPressed: () => onAction(SigLookAction.unequip),
            ),
          },
        ],
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({required this.palette, required this.text});

  final SignaturePalette palette;
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    height: 54,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: palette.surfaceHigh,
      borderRadius: BorderRadius.circular(SigRadii.button),
      border: Border.all(color: palette.surfaceEdge),
    ),
    child: Text(
      text.toUpperCase(),
      style: SigType.label.copyWith(color: palette.textMuted),
    ),
  );
}
