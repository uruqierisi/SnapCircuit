import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/shared/signature/sig_widgets.dart';

/// A two-button confirmation for spending coins: the price is stated
/// before anything is charged, and dismissing it charges nothing.
class SigConfirmSheet extends StatelessWidget {
  const SigConfirmSheet({
    required this.palette,
    required this.title,
    required this.price,
    required this.balance,
    required this.onConfirm,
    required this.onCancel,
    super.key,
  });

  final SignaturePalette palette;
  final String title;
  final int price;
  final int balance;
  final VoidCallback onConfirm;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final p = palette;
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
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title.toUpperCase(),
            style: SigType.headline.copyWith(color: p.text),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              SigCoinCount(palette: p, amount: price, size: 22),
              const Spacer(),
              Text(
                'BALANCE AFTER · ${balance - price}',
                style: SigType.label.copyWith(color: p.textMuted),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SigButton(
            palette: p,
            label: 'BUY FOR $price',
            onPressed: onConfirm,
            colour: p.success,
          ),
          const SizedBox(height: 10),
          SigButton(
            palette: p,
            label: 'CANCEL',
            onPressed: onCancel,
            colour: p.surfaceHigh,
            height: 50,
          ),
        ],
      ),
    );
  }
}
