import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/features/store/sig_confirm_parts.dart';
import 'package:snap_circuit/shared/signature/sig_icons.dart';
import 'package:snap_circuit/shared/signature/sig_ink.dart';
import 'package:snap_circuit/shared/signature/sig_widgets.dart';

/// A confirmation for spending coins. It states the product, what the
/// player receives, the price and the balance before and after, before
/// anything is charged. Cancelling or dismissing charges nothing, and
/// only the first decision counts, so a double tap cannot buy twice or
/// close the screen underneath. When the balance is short it says how
/// many coins are still needed and where coins come from, and offers no
/// purchase (Phase 18B).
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
    this.onEarn,
    super.key,
  });

  /// When short of coins: leave for Home to play and earn (Phase 18C).
  final VoidCallback? onEarn;

  final SignaturePalette palette;

  /// The product, e.g. "3 × Undo".
  final String title;

  /// What the player receives, e.g. "Adds 3 Undos to your boosters."
  final String detail;
  final int price;

  /// The balance now, before paying.
  final int balance;
  final VoidCallback onConfirm;
  final VoidCallback onCancel;

  /// The product's artwork.
  final Widget? art;

  /// Opens [sheet] as a modal bottom sheet sized to its content. The
  /// default modal caps a sheet at 9/16 of the screen, which cut off the
  /// short-of-coins actions on phones (Phase 18D); on very small screens
  /// the sheet scrolls instead.
  static Future<bool?> show(
    BuildContext context, {
    required SignaturePalette palette,
    required WidgetBuilder sheet,
  }) => showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: palette.scrim,
    builder: sheet,
  );

  @override
  State<SigConfirmSheet> createState() => _SigConfirmSheetState();
}

class _SigConfirmSheetState extends State<SigConfirmSheet> {
  bool _decided = false;

  bool get _short => widget.balance < widget.price;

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
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SigConfirmStage(
              palette: p,
              art: w.art,
              title: w.title,
              tag: _short ? 'NOT ENOUGH COINS' : 'CONFIRM PURCHASE',
              short: _short,
            ),
            const SizedBox(height: 8),
            Text(
              w.detail,
              textAlign: TextAlign.center,
              style: SigType.body.copyWith(color: p.textMuted, fontSize: 14),
            ),
            const SizedBox(height: 12),
            SigReceipt(
              palette: p,
              children: [
                _Line(palette: p, label: 'YOUR BALANCE', amount: w.balance),
                _Line(palette: p, label: 'PRICE', amount: w.price, minus: true),
                Divider(color: p.surfaceEdge, height: 14, thickness: 1.5),
                if (_short)
                  _Line(
                    palette: p,
                    label: 'STILL NEEDED',
                    amount: w.price - w.balance,
                    strong: true,
                    colour: p.danger,
                  )
                else
                  _Line(
                    palette: p,
                    label: 'BALANCE AFTER',
                    amount: w.balance - w.price,
                    strong: true,
                  ),
              ],
            ),
            if (_short) ...[
              const SizedBox(height: 10),
              Text(
                'Earn coins by winning levels, from the Daily Power Spin '
                'and from Journey Rewards.',
                textAlign: TextAlign.center,
                style: SigType.body.copyWith(color: p.textMuted, fontSize: 14),
              ),
              const SizedBox(height: 16),
              if (w.onEarn case final earn?) ...[
                SigButton(
                  palette: p,
                  label: 'PLAY TO EARN COINS',
                  colour: p.success,
                  onPressed: _decided ? null : () => _decide(earn),
                ),
                const SizedBox(height: 10),
              ],
              SigButton.secondary(
                palette: p,
                label: 'OK',
                onPressed: _decided ? null : () => _decide(w.onCancel),
              ),
            ] else ...[
              const SizedBox(height: 16),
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
          ],
        ),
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
    this.minus = false,
    this.colour,
  });

  final SignaturePalette palette;
  final String label;
  final int amount;
  final bool strong;

  /// Shown as a deduction ("− 105").
  final bool minus;
  final Color? colour;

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
                color: colour ?? (strong ? p.text : p.textMuted),
              ),
            ),
            const Spacer(),
            SigArt(size: 18, draw: (c) => SigIcons.coin(c, p)),
            const SizedBox(width: 6),
            Text(
              minus ? '− $amount' : '$amount',
              style: SigType.counter.copyWith(
                color: colour ?? p.text,
                fontSize: strong ? 22 : 18,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
