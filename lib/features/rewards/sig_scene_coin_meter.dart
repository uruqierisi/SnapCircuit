import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/shared/signature/sig_widgets.dart';

/// The coin balance shown inside a reward scene (Phase 18C). It shows
/// [amount], the *presented* balance: the owner keeps it at the
/// pre-reward value until the reward has been revealed and flown here,
/// then raises it, so the count rolls up with a small bump. The saved
/// balance is never held back; only this display is.
class SigSceneCoinMeter extends StatelessWidget {
  const SigSceneCoinMeter({
    required this.amount,
    this.palette = SignaturePalette.darkMode,
    super.key,
  });

  final int amount;
  final SignaturePalette palette;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return TweenAnimationBuilder<double>(
      tween: Tween(end: amount.toDouble()),
      duration: SigMotion.coinRoll,
      curve: Curves.easeOutCubic,
      builder: (context, value, _) {
        final rolling = (value - amount).abs() >= 0.5;
        return AnimatedScale(
          scale: rolling ? 1.1 : 1,
          duration: SigMotion.quick,
          curve: Curves.easeOutBack,
          child: Container(
            padding: const EdgeInsets.fromLTRB(8, 5, 12, 5),
            decoration: BoxDecoration(
              color: p.surface.withValues(alpha: 0.82),
              borderRadius: BorderRadius.circular(SigRadii.chip * 2),
              border: Border.all(
                color: rolling ? p.gold : p.surfaceEdge,
                width: 1.5,
              ),
            ),
            child: SigCoinCount(palette: p, amount: value.round(), size: 22),
          ),
        );
      },
    );
  }
}
