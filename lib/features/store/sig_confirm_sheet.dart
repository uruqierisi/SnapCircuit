import 'dart:async';
import 'dart:math' as math;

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
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            _short ? 'NOT ENOUGH COINS' : 'CONFIRM PURCHASE',
            style: SigType.label.copyWith(
              color: _short ? p.danger : p.textMuted,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              if (w.art case final art?) ...[
                _Pedestal(palette: p, child: art),
                const SizedBox(width: 16),
              ],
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
          _Line(palette: p, label: 'YOUR BALANCE', amount: w.balance),
          _Line(palette: p, label: 'PRICE', amount: w.price, minus: true),
          Divider(color: p.surfaceEdge, height: 14, thickness: 1.5),
          if (_short) ...[
            _Line(
              palette: p,
              label: 'STILL NEEDED',
              amount: w.price - w.balance,
              strong: true,
              colour: p.danger,
            ),
            const SizedBox(height: 10),
            Text(
              'Earn coins by winning levels, from the Daily Power Spin '
              'and from Journey Rewards.',
              textAlign: TextAlign.center,
              style: SigType.body.copyWith(color: p.textMuted, fontSize: 14),
            ),
            const SizedBox(height: 16),
            SigButton(
              palette: p,
              label: 'OK',
              onPressed: _decided ? null : () => _decide(w.onCancel),
            ),
          ] else ...[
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

/// The product on a lit energy pedestal: a soft disc of light under it
/// and a slow bob, so the thing being bought is the hero of the panel.
class _Pedestal extends StatefulWidget {
  const _Pedestal({required this.palette, required this.child});

  final SignaturePalette palette;
  final Widget child;

  @override
  State<_Pedestal> createState() => _PedestalState();
}

class _PedestalState extends State<_Pedestal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _bob = AnimationController(
    vsync: this,
    duration: SigMotion.spinIdle,
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !MediaQuery.disableAnimationsOf(context)) {
        unawaited(_bob.repeat());
      }
    });
  }

  @override
  void dispose() {
    _bob.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    return SizedBox.square(
      dimension: 104,
      child: AnimatedBuilder(
        animation: _bob,
        builder: (context, child) {
          final y = math.sin(_bob.value * 2 * math.pi) * 3;
          return Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        p.energyOf(0).withValues(alpha: 0.38),
                        p.energyOf(0).withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
              Transform.translate(offset: Offset(0, y), child: child),
            ],
          );
        },
        child: widget.child,
      ),
    );
  }
}
