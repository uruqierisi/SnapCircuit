import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/features/daily/daily_providers.dart';
import 'package:snap_circuit/features/daily/sig_daily_icons.dart';
import 'package:snap_circuit/features/daily/sig_rail_button.dart';
import 'package:snap_circuit/features/gameplay/player_controller.dart';
import 'package:snap_circuit/features/journey/journey_providers.dart';
import 'package:snap_circuit/features/settings/feedback_provider.dart';
import 'package:snap_circuit/features/spin/sig_spin_sheet.dart';
import 'package:snap_circuit/game/progression/player_spin.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/reward_delta.dart';
import 'package:snap_circuit/services/audio/sig_feedback.dart';

/// The Daily Power Spin entry on Home (Phase 17, D-072): a rail button
/// with a dot while today's free spin waits, and the spin sheet.
class SigSpinEntry extends ConsumerStatefulWidget {
  const SigSpinEntry({required this.palette, super.key});

  final SignaturePalette palette;

  @override
  ConsumerState<SigSpinEntry> createState() => _SigSpinEntryState();
}

class _SigSpinEntryState extends ConsumerState<SigSpinEntry> {
  bool _busy = false;

  int get _today => localDayAt(ref.read(clockProvider)());

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final player = ref.watch(playerControllerProvider).value?.player;
    if (player == null) return const SizedBox.shrink();
    final ready = player.rewards.spin.canSpin(_today);
    return SigRailButton(
      palette: p,
      label: 'SPIN',
      semantics: ready
          ? 'Power spin, free spin ready'
          : 'Power spin, used today',
      dot: ready,
      draw: (c) => SigDailyIcons.rotor(c, p),
      onTap: () => unawaited(_openSpin()),
    );
  }

  /// The Daily Power Spin (Phase 17, D-072). The draw is made and saved
  /// by the player controller before the wheel turns.
  Future<void> _openSpin() async {
    if (_busy) return;
    _busy = true;
    try {
      ref.read(feedbackProvider).play(SigSound.ui);
      final p = widget.palette;
      final player = ref.read(playerControllerProvider).value?.player;
      if (player == null) return;
      final today = _today;
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        barrierColor: p.scrim,
        builder: (sheet) => SigSpinSheet(
          palette: p,
          wheel: ref.read(powerSpinProvider),
          canSpin: player.rewards.spin.canSpin(today),
          lastSection: player.rewards.spin.lastSection,
          untilNext: () {
            final now = DateTime.fromMillisecondsSinceEpoch(
              ref.read(clockProvider)(),
            );
            return DateTime(now.year, now.month, now.day + 1).difference(now);
          },
          onSpin: _spin,
          feedback: ref.read(feedbackProvider),
          onClose: () => Navigator.of(sheet).pop(),
        ),
      );
    } finally {
      _busy = false;
    }
  }

  Future<SpinDraw?> _spin() async {
    final wheel = ref.read(powerSpinProvider);
    final before = ref.read(playerControllerProvider).value?.player;
    final random = ref.read(spinRandomProvider);
    final outcome = await ref
        .read(playerControllerProvider.notifier)
        .command(
          (player, _, config, now) =>
              player.spin(wheel, config, localDayAt(now), random, nowMs: now),
        );
    if (outcome case PlayerUpdated(:final state)) {
      final section = state.rewards.spin.lastSection;
      if (section == null) return null;
      final lines = before == null
          ? const <RewardLine>[]
          : RewardDelta.between(before, state).gains;
      return (section: section, lines: lines);
    }
    ref.read(feedbackProvider).play(SigSound.invalid);
    return null;
  }
}
