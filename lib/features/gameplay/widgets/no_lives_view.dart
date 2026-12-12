import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:snap_circuit/app/theme/tokens/dimensions.dart';
import 'package:snap_circuit/features/gameplay/player_controller.dart';
import 'package:snap_circuit/features/gameplay/widgets/result_panels.dart';
import 'package:snap_circuit/game/progression/player_state.dart';

/// The out-of-lives card with a countdown that ticks every second. [onPlay]
/// is offered once a life has refilled.
class NoLivesView extends ConsumerStatefulWidget {
  const NoLivesView({required this.player, required this.onPlay, super.key});

  final PlayerState player;
  final VoidCallback onPlay;

  @override
  ConsumerState<NoLivesView> createState() => _NoLivesViewState();
}

class _NoLivesViewState extends ConsumerState<NoLivesView> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(Motion.countdownTick, (_) => setState(() {}));
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final config = ref.read(economyConfigProvider);
    final now = ref.read(clockProvider)();
    final lives = widget.player.lives.refresh(
      nowMs: now,
      max: config.maxLives,
      regen: config.lifeRegen,
    );
    return NoLivesPanel(
      millisUntilNext: lives.millisUntilNext(
        nowMs: now,
        max: config.maxLives,
        regen: config.lifeRegen,
      ),
      onRetry: lives.count > 0 ? widget.onPlay : null,
    );
  }
}
