import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snap_circuit/app/shell/progress_provider.dart';
import 'package:snap_circuit/app/shell/sig_navigation.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/features/daily/daily_providers.dart';
import 'package:snap_circuit/features/daily/sig_challenge_sheet.dart';
import 'package:snap_circuit/features/daily/sig_daily_rail.dart';
import 'package:snap_circuit/features/daily/sig_daily_sheet.dart';
import 'package:snap_circuit/features/gameplay/player_controller.dart';
import 'package:snap_circuit/features/settings/feedback_provider.dart';
import 'package:snap_circuit/game/progression/player_daily.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/services/audio/sig_feedback.dart';

/// The daily systems on Home (Phase 9, D-061), bound to the real save:
/// the rail, the daily reward sheet and the daily challenge sheet.
class SigDailyEntry extends ConsumerStatefulWidget {
  const SigDailyEntry({required this.palette, super.key});

  final SignaturePalette palette;

  @override
  ConsumerState<SigDailyEntry> createState() => _SigDailyEntryState();
}

class _SigDailyEntryState extends ConsumerState<SigDailyEntry> {
  bool _busy = false;

  int get _today => localDayAt(ref.read(clockProvider)());

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final player = ref.watch(playerControllerProvider).value?.player;
    if (player == null) return const SizedBox.shrink();
    final today = _today;
    // Start building today's challenge now, off the UI thread.
    ref.watch(dailyPuzzleProvider(today));
    final s = player.dailyStatus(ref.read(economyConfigProvider), today);
    return SigDailyRail(
      palette: p,
      data: (
        rewardReady: s.canClaim,
        challengeOpen: s.challengeOpen,
        voltage: s.voltage,
        window: s.window,
      ),
      onReward: () => unawaited(_openReward()),
      onChallenge: () => unawaited(_openChallenge()),
    );
  }

  Future<void> _openReward() async {
    if (_busy) return;
    _busy = true;
    try {
      ref.read(feedbackProvider).play(SigSound.ui);
      final p = widget.palette;
      final claim = await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        barrierColor: p.scrim,
        builder: (sheet) => Consumer(
          builder: (context, ref, _) {
            final player = ref.watch(playerControllerProvider).value?.player;
            final config = ref.read(economyConfigProvider);
            if (player == null) return const SizedBox.shrink();
            final s = player.dailyStatus(config, _today);
            return SigDailySheet(
              palette: p,
              data: (
                cycle: config.dailyRewards,
                claims: player.daily.claims,
                canClaim: s.canClaim,
                voltage: s.voltage,
                window: s.window,
                voltageBonus: config.voltageBonusCoins,
              ),
              onClaim: () => Navigator.of(sheet).pop(true),
              onClose: () => Navigator.of(sheet).pop(false),
            );
          },
        ),
      );
      if (claim == true && mounted) await _claim();
    } finally {
      _busy = false;
    }
  }

  Future<void> _claim() async {
    final before = ref.read(playerControllerProvider).value?.player;
    final config = ref.read(economyConfigProvider);
    final outcome = await ref
        .read(playerControllerProvider.notifier)
        .command(
          (player, _, config, now) =>
              player.claimDaily(config, localDayAt(now), nowMs: now),
        );
    if (!mounted) return;
    final paid = outcome is PlayerUpdated && before != null;
    ref.read(feedbackProvider).play(paid ? SigSound.coin : SigSound.invalid);
    final step = before == null
        ? null
        : config.dailyRewards[before.daily.claims % config.dailyRewards.length];
    final bonus =
        outcome is PlayerUpdated &&
        outcome.state.daily.voltageBonusDay != before?.daily.voltageBonusDay;
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            !paid || step == null
                ? 'Already claimed today. Come back tomorrow.'
                : 'Collected ${dailyRewardText(step)}.'
                      '${bonus ? ' Full Voltage: +${config.voltageBonusCoins} coins!' : ''}',
          ),
        ),
      );
  }

  Future<void> _openChallenge() async {
    if (_busy) return;
    _busy = true;
    try {
      ref.read(feedbackProvider).play(SigSound.ui);
      final p = widget.palette;
      final today = _today;
      final play = await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        barrierColor: p.scrim,
        builder: (sheet) => Consumer(
          builder: (context, ref, _) {
            final player = ref.watch(playerControllerProvider).value?.player;
            final config = ref.read(economyConfigProvider);
            final puzzle = ref.watch(dailyPuzzleProvider(today)).value;
            if (player == null) return const SizedBox.shrink();
            return SigChallengeSheet(
              palette: p,
              data: (
                puzzle: puzzle,
                rewardOpen: player.dailyStatus(config, today).challengeOpen,
                reward: config.dailyChallengeCoins,
                inProgress: ref.read(attemptLevelProvider) == 0,
                wins: player.daily.challengeWins,
              ),
              onPlay: () => Navigator.of(sheet).pop(true),
              onClose: () => Navigator.of(sheet).pop(false),
            );
          },
        ),
      );
      final puzzle = ref.read(dailyPuzzleProvider(today)).value;
      if (play == true && puzzle != null && mounted) {
        await SigNavigation.challenge(context, ref, puzzle);
      }
    } finally {
      _busy = false;
    }
  }
}
