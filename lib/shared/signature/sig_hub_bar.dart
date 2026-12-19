import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/shared/signature/sig_pressable.dart';

/// One bottom-bar destination: its label and an icon drawn for the
/// selected or resting state.
typedef SigHubItem = ({
  String label,
  Widget Function(bool selected) icon,
  String? badge,
});

/// The hub's bottom navigation: a recessed busbar with one contact per
/// destination. The selected contact is energised (raised, lit rim and a
/// charged strip on the bar), the others rest in steel. Original to SNAP
/// CIRCUIT (D-058).
class SigHubBar extends StatelessWidget {
  const SigHubBar({
    required this.palette,
    required this.items,
    required this.selected,
    required this.onSelect,
    super.key,
  });

  final SignaturePalette palette;
  final List<SigHubItem> items;
  final int selected;
  final ValueChanged<int> onSelect;

  /// The badge as drawn: its leading count ("11 NEW" → "11", capped at
  /// "99+"), or the text itself when it has no count.
  static String compact(String badge) {
    final n = int.tryParse(badge.split(' ').first);
    if (n == null) return badge;
    return n > 99 ? '99+' : '$n';
  }

  /// Bar height above the system inset.
  static const double height = 76;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final inset = MediaQuery.paddingOf(context).bottom;
    return Container(
      padding: EdgeInsets.fromLTRB(10, 8, 10, 8 + inset),
      decoration: BoxDecoration(
        color: p.tray,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(SigRadii.bar),
        ),
        border: Border(top: BorderSide(color: p.trayRim, width: 2)),
        boxShadow: [
          BoxShadow(
            color: p.shadow,
            offset: const Offset(0, -2),
            blurRadius: 10,
          ),
        ],
      ),
      child: SizedBox(
        height: height - 16,
        child: Row(
          children: [
            for (final (i, item) in items.indexed)
              Expanded(
                child: _Contact(
                  palette: p,
                  item: item,
                  selected: i == selected,
                  onTap: () => onSelect(i),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Contact extends StatelessWidget {
  const _Contact({
    required this.palette,
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final SignaturePalette palette;
  final SigHubItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final lit = p.energyOf(0);
    final badge = item.badge;
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: '${item.label} tab${badge == null ? '' : ', $badge'}',
      onTap: onTap,
      excludeSemantics: true,
      child: SigPressable(
        onTap: onTap,
        child: AnimatedContainer(
          duration: SigMotion.tab,
          curve: SigMotion.outCurve,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            color: selected ? p.surface : p.tray,
            borderRadius: BorderRadius.circular(SigRadii.tool),
            border: Border.all(
              color: selected ? lit : p.tray,
              width: selected ? 2 : 0,
            ),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: lit.withValues(alpha: 0.35),
                      blurRadius: 12,
                    ),
                  ]
                : const [],
          ),
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              // Large text sizes shrink the tab's content to its slot
              // rather than overflowing it.
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Opacity(
                      opacity: selected ? 1 : 0.62,
                      child: SizedBox.square(
                        dimension: 32,
                        child: Center(child: item.icon(selected)),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.label,
                      style: SigType.label.copyWith(
                        color: selected ? p.text : p.textOnTray,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              if (badge != null)
                // A compact count in the corner, clear of the icon
                // (Phase 18C); screen readers hear the full badge.
                Positioned(
                  top: -5,
                  right: -3,
                  child: ExcludeSemantics(
                    child: _Badge(palette: p, text: SigHubBar.compact(badge)),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.palette, required this.text});

  final SignaturePalette palette;
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
    padding: const EdgeInsets.symmetric(horizontal: 5),
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: palette.danger,
      borderRadius: BorderRadius.circular(SigRadii.chip),
      border: Border.all(color: palette.surface, width: 1.5),
    ),
    child: Text(
      text,
      style: SigType.label.copyWith(color: palette.onAccent, fontSize: 11),
    ),
  );
}
