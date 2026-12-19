import 'dart:async';

import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/features/gameplay/sig_gameplay_flow.dart';
import 'package:snap_circuit/services/audio/sig_feedback.dart';
import 'package:snap_circuit/shared/signature/sig_moves_transfer.dart';

/// The moment Out of Moves is recovered (Phase 18C Part 2): energy runs
/// from where the panel was to the moves counter, which charges and shows
/// the moves gained while Ohmi cheers. Purely presentation: the moves are
/// already saved when it starts, and play is never blocked by it.
mixin SigGameplayRecovery on SigGameplayFlow {
  final GlobalKey movesKey = GlobalKey();
  late final AnimationController gain = AnimationController(
    vsync: this,
    duration: SigMotion.movesGain,
  );

  /// Moves the recovery added (0 for an armed Free Turn).
  int movesGained = 0;

  @override
  void onRecovered(int movesLeft) {
    movesGained = movesLeft;
    feedback.play(SigSound.movesGain);
    gain.duration = calm ? SigMotion.panelIn : SigMotion.movesGain;
    unawaited(gain.forward(from: 0));
  }

  /// The moves counter's centre in the stack, for the transfer.
  Offset? movesTarget() {
    final box = movesKey.currentContext?.findRenderObject();
    final stack = stackKey.currentContext?.findRenderObject();
    if (box is! RenderBox || stack is! RenderBox || !box.hasSize) return null;
    return box.localToGlobal(const Offset(36, 38), ancestor: stack);
  }

  /// The moves counter's flare now.
  double get movesCharge => SigMovesTransfer.charge(gain.value);

  /// The transfer layer while it runs (nothing otherwise).
  Widget movesTransfer(SignaturePalette p) {
    final to = movesTarget();
    return gain.isAnimating && to != null
        ? SigMovesTransfer(palette: p, k: gain.value, to: to, still: calm)
        : const SizedBox.shrink();
  }

  @override
  void dispose() {
    gain.dispose();
    super.dispose();
  }
}
