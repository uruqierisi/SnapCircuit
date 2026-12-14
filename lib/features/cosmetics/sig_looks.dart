import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/features/cosmetics/sig_cosmetic_preview.dart';
import 'package:snap_circuit/game/cosmetics/cosmetic_catalog.dart';
import 'package:snap_circuit/game/progression/player_cosmetics.dart';
import 'package:snap_circuit/shared/signature/sig_icons.dart';
import 'package:snap_circuit/shared/signature/sig_ink.dart';
import 'package:snap_circuit/shared/signature/sig_layers.dart';
import 'package:snap_circuit/shared/signature/sig_pressable.dart';
import 'package:snap_circuit/shared/signature/sig_widgets.dart';

/// One shop entry as shown.
typedef SigLookEntry = ({CosmeticItem item, CosmeticStatus status});

/// The Looks shop (Phase 17.9, D-073): coin-only styles in five tabs,
/// each card a live preview of the real look. Looks never change a puzzle.
class SigLooks extends StatelessWidget {
  const SigLooks({
    required this.palette,
    required this.coins,
    required this.tab,
    required this.entries,
    required this.onTab,
    required this.onOpen,
    this.onBack,
    super.key,
  });

  final SignaturePalette palette;
  final int coins;
  final CosmeticCategory tab;

  /// Every catalog item with its status (all tabs).
  final List<SigLookEntry> entries;
  final ValueChanged<CosmeticCategory> onTab;
  final ValueChanged<CosmeticItem> onOpen;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final shown = [
      for (final e in entries)
        if (e.item.category == tab) e,
    ];
    return Stack(
      children: [
        Positioned.fill(child: SigBackdrop(palette: p)),
        SafeArea(
          bottom: false,
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                sliver: SliverList.list(
                  children: [
                    Row(
                      children: [
                        if (onBack case final back?) ...[
                          SigBackButton(palette: p, onTap: back),
                          const SizedBox(width: 10),
                        ],
                        Expanded(
                          child: Text(
                            'LOOKS',
                            style: SigType.headline.copyWith(color: p.text),
                          ),
                        ),
                        SigCoinCount(palette: p, amount: coins, size: 24),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Styles for coins earned in play. Looks never change '
                      'a puzzle, a move or a reward.',
                      style: SigType.body.copyWith(color: p.textMuted),
                    ),
                    const SizedBox(height: 12),
                    _Tabs(palette: p, tab: tab, entries: entries, onTab: onTab),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                sliver: SliverGrid.builder(
                  itemCount: shown.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.8,
                  ),
                  itemBuilder: (context, i) => _Card(
                    palette: p,
                    entry: shown[i],
                    onTap: () => onOpen(shown[i].item),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Tabs extends StatelessWidget {
  const _Tabs({
    required this.palette,
    required this.tab,
    required this.entries,
    required this.onTab,
  });

  final SignaturePalette palette;
  final CosmeticCategory tab;
  final List<SigLookEntry> entries;
  final ValueChanged<CosmeticCategory> onTab;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final c in CosmeticCategory.values) ...[
            () {
              final mine = entries.where((e) => e.item.category == c);
              final owned = mine
                  .where((e) => e.status.index >= CosmeticStatus.owned.index)
                  .length;
              final on = c == tab;
              return Semantics(
                button: true,
                selected: on,
                label: '${c.label}, $owned of ${mine.length} owned',
                excludeSemantics: true,
                child: SigPressable(
                  onTap: () => onTab(c),
                  child: AnimatedContainer(
                    duration: SigMotion.tab,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: on ? p.accent : p.surface,
                      borderRadius: BorderRadius.circular(SigRadii.chip),
                      border: Border.all(
                        color: on ? p.accent : p.surfaceEdge,
                        width: 1.5,
                      ),
                      boxShadow: on
                          ? [
                              BoxShadow(
                                color: p.accent.withValues(alpha: 0.35),
                                blurRadius: 10,
                                offset: const Offset(0, 3),
                              ),
                            ]
                          : null,
                    ),
                    child: Text(
                      '${c.tab} $owned/${mine.length}',
                      style: SigType.label.copyWith(
                        color: on ? p.onAccent : p.text,
                      ),
                    ),
                  ),
                ),
              );
            }(),
            const SizedBox(width: 8),
          ],
        ],
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({
    required this.palette,
    required this.entry,
    required this.onTap,
  });

  final SignaturePalette palette;
  final SigLookEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final item = entry.item;
    final status = entry.status;
    final equipped = status == CosmeticStatus.equipped;
    return Semantics(
      button: true,
      label: '${item.name}, ${statusLabel(item, status)}',
      excludeSemantics: true,
      child: SigPressable(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(SigRadii.panel),
            border: Border.all(
              color: equipped ? p.accent : p.surfaceEdge,
              width: equipped ? 2.5 : 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: p.shadow,
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(SigRadii.chip),
                  child: ColoredBox(
                    color: p.surfaceHigh,
                    child: SigCosmeticPreview(
                      palette: p,
                      item: item,
                      t: 0.6,
                      dim: status == CosmeticStatus.locked,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                item.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: SigType.body.copyWith(
                  color: p.text,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              _StatusPill(palette: p, item: item, status: status),
            ],
          ),
        ),
      ),
    );
  }
}

/// Spoken and shown status of [item].
String statusLabel(CosmeticItem item, CosmeticStatus status) =>
    switch (status) {
      CosmeticStatus.locked =>
        item.world == null
            ? 'unlocks at level ${item.unlockLevel}'
            : 'unlocks in world ${item.world! + 1}',
      CosmeticStatus.available => '${item.price} coins',
      CosmeticStatus.owned => 'owned',
      CosmeticStatus.equipped => 'equipped',
    };

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.palette,
    required this.item,
    required this.status,
  });

  final SignaturePalette palette;
  final CosmeticItem item;
  final CosmeticStatus status;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final (text, colour, fg) = switch (status) {
      CosmeticStatus.locked => (
        item.world == null
            ? 'LEVEL ${item.unlockLevel}'
            : 'WORLD ${item.world! + 1}',
        p.surfaceHigh,
        p.textMuted,
      ),
      CosmeticStatus.available => ('${item.price}', p.surfaceHigh, p.text),
      CosmeticStatus.owned => ('OWNED', p.surfaceHigh, p.success),
      CosmeticStatus.equipped => ('EQUIPPED', p.accent, p.onAccent),
    };
    return Container(
      height: 28,
      decoration: BoxDecoration(
        color: colour,
        borderRadius: BorderRadius.circular(SigRadii.chip),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (status == CosmeticStatus.available) ...[
            SigArt(size: 16, draw: (c) => SigIcons.coin(c, p)),
            const SizedBox(width: 4),
          ],
          if (status == CosmeticStatus.locked) ...[
            SigArt(size: 14, draw: (c) => SigIcons.lock(c, p, p.textMuted)),
            const SizedBox(width: 4),
          ],
          Text(text, style: SigType.label.copyWith(color: fg)),
        ],
      ),
    );
  }
}
