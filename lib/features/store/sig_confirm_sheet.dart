import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/shared/signature/sig_icons.dart';
import 'package:snap_circuit/shared/signature/sig_ink.dart';
import 'package:snap_circuit/shared/signature/sig_widgets.dart';

/// A confirmation for spending coins. It states the product, what the
/// player receives, the price and the balance before and after, before
/// anything is charged. Cancelling or dismissing charges nothing, and
/// only the first decision counts, so a double tap cannot buy twice or
/// close the screen underneath.
class SigConfirmSheet extends StatefulWidget {
  const SigConfirmSheet({
    required this.palette,
    required this.title,
    required this.detail,
    required this.price,
    required this.balance,
    required this.onConfirm,
    required this.onCancel,
    this.art,
    super.key,
  });

  final SignaturePalette palette;

  /// The product, e.g. "3 × Undo".
  final String title;

  /// What the player receives, e.g. "Adds 3 Undo to your boosters."
  final String detail;
  final int price;

  /// The balance now, before paying.
  final int balance;
  final VoidCallback onConfirm;
  final VoidCallback onCancel;

  /// The product's artwork.
  final Widget? art;

  @override
  State<SigConfirmSheet> createState() => _SigConfirmSheetState();
}

class _SigConfirmSheetState extends State<SigConfirmSheet> {
  bool _decided = false;

  void _decide(VoidCallback action) {
    if (_decided) return;
    setState(() => _decided = true);
    action();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final w = widget;
    return Container(
      padding: EdgeInsets.fromLTRB(
        22,
        18,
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
            'CONFIRM PURCHASE',
            style: SigType.label.copyWith(color: p.textMuted),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              if (w.art case final art?) ...[art, const SizedBox(width: 14)],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      w.title.toUpperCase(),
                      style: SigType.headline.copyWith(color: p.text),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      w.detail,
                      style: SigType.body.copyWith(
                        color: p.textMuted,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _Line(palette: p, label: 'PRICE', amount: w.price),
          _Line(palette: p, label: 'YOUR BALANCE', amount: w.balance),
          Divider(color: p.surfaceEdge, height: 14, thickness: 1.5),
          _Line(
            palette: p,
            label: 'BALANCE AFTER',
            amount: w.balance - w.price,
            strong: true,
          ),
          const SizedBox(height: 18),
          SigButton(
            palette: p,
            label: 'BUY FOR ${w.price}',
            onPressed: _decided ? null : () => _decide(w.onConfirm),
            colour: p.success,
          ),
          const SizedBox(height: 10),
          SigButton.secondary(
            palette: p,
            label: 'CANCEL',
            onPressed: _decided ? null : () => _decide(w.onCancel),
          ),
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({
    required this.palette,
    required this.label,
    required this.amount,
    this.strong = false,
  });

  final SignaturePalette palette;
  final String label;
  final int amount;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Semantics(
      container: true,
      label: '$label $amount coins',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          children: [
            Text(
              label,
              style: SigType.label.copyWith(
                color: strong ? p.text : p.textMuted,
              ),
            ),
            const Spacer(),
            SigArt(size: 18, draw: (c) => SigIcons.coin(c, p)),
            const SizedBox(width: 6),
            Text(
              '$amount',
              style: SigType.counter.copyWith(
                color: p.text,
                fontSize: strong ? 22 : 18,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
