import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/features/ads/ad_flow.dart';
import 'package:snap_circuit/features/ads/ad_providers.dart';
import 'package:snap_circuit/features/daily/sig_daily_sheet.dart';
import 'package:snap_circuit/features/daily/sig_rail_button.dart';
import 'package:snap_circuit/features/gameplay/player_controller.dart';
import 'package:snap_circuit/features/settings/feedback_provider.dart';
import 'package:snap_circuit/game/ads/ad_config.dart';
import 'package:snap_circuit/game/economy/daily_reward.dart';
import 'package:snap_circuit/game/progression/player_ads.dart';
import 'package:snap_circuit/services/audio/sig_feedback.dart';
import 'package:snap_circuit/shared/signature/sig_button.dart';
import 'package:snap_circuit/shared/signature/sig_ink.dart';

/// Watch & Earn on Home (Phase 11, D-064): up to three voluntary
/// rewarded ads a day, each with its reward stated up front. Shown only
/// when an ad provider is configured and today's rewards remain; without
/// a provider (every release build today) it does not appear.
class SigWatchEarnEntry extends ConsumerWidget {
  const SigWatchEarnEntry({required this.palette, super.key});

  final SignaturePalette palette;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = palette;
    final config = ref.watch(adConfigProvider);
    final player = ref.watch(playerControllerProvider).value?.player;
    if (player == null ||
        !config.enabled ||
        !ref.watch(adServiceProvider).isLive) {
      return const SizedBox.shrink();
    }
    final status = player.watchEarnStatus(config, adToday(ref));
    if (status.next == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: SigRailButton(
        palette: p,
        label: 'ENERGY',
        semantics:
            'Watch and earn, ${status.max - status.watched} rewards left today',
        dot: false,
        draw: (c) => drawEnergyScreen(c, p),
        onTap: () => unawaited(_open(context, ref)),
      ),
    );
  }

  Future<void> _open(BuildContext context, WidgetRef ref) async {
    final p = palette;
    ref.read(feedbackProvider).play(SigSound.ui);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: p.scrim,
      builder: (sheet) => Consumer(
        builder: (context, ref, _) {
          final player = ref.watch(playerControllerProvider).value?.player;
          if (player == null) return const SizedBox.shrink();
          final config = ref.watch(adConfigProvider);
          return SigWatchEarnSheet(
            palette: p,
            config: config,
            watched: player.watchEarnStatus(config, adToday(ref)).watched,
            onWatch: () => _watch(ref),
            onClose: () => Navigator.of(sheet).pop(),
          );
        },
      ),
    );
  }

  Future<String?> _watch(WidgetRef ref) async {
    final result = await watchRewardedAd(
      ref,
      (token) => ref
          .read(playerControllerProvider.notifier)
          .command(
            (p, _, economy, now) => p.claimWatchReward(
              ref.read(adConfigProvider),
              economy,
              adToday(ref),
              token,
              nowMs: now,
            ),
          ),
    );
    if (result == AdFlowResult.rewarded) {
      ref.read(feedbackProvider).play(SigSound.coin);
    }
    return adFlowMessage(result);
  }
}

/// The Watch & Earn sheet: today's three steps, the next reward, and a
/// clear statement that ads are optional.
class SigWatchEarnSheet extends StatefulWidget {
  const SigWatchEarnSheet({
    required this.palette,
    required this.config,
    required this.watched,
    required this.onWatch,
    required this.onClose,
    super.key,
  });

  final SignaturePalette palette;
  final AdConfig config;
  final int watched;

  /// Shows one ad; returns a notice to show, or null after a reward.
  final Future<String?> Function() onWatch;
  final VoidCallback onClose;

  @override
  State<SigWatchEarnSheet> createState() => _SigWatchEarnSheetState();
}

class _SigWatchEarnSheetState extends State<SigWatchEarnSheet> {
  bool _busy = false;
  String? _notice;

  Future<void> _tap() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _notice = null;
    });
    final notice = await widget.onWatch();
    if (mounted) {
      setState(() {
        _busy = false;
        _notice = notice;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final rewards = widget.config.watchEarnRewards
        .take(widget.config.watchEarnDailyMax)
        .toList();
    final done = widget.watched >= rewards.length;
    return SigSheetFrame(
      palette: p,
      children: [
        Text(
          'WATCH & EARN',
          textAlign: TextAlign.center,
          style: SigType.headline.copyWith(color: p.text, fontSize: 26),
        ),
        const SizedBox(height: 4),
        Text(
          'Optional. Ads are never needed to play.',
          textAlign: TextAlign.center,
          style: SigType.body.copyWith(color: p.textMuted),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            for (final (i, r) in rewards.indexed) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: _Step(
                  palette: p,
                  reward: r,
                  collected: i < widget.watched,
                  next: i == widget.watched,
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 16),
        if (_notice case final notice?) ...[
          Semantics(
            liveRegion: true,
            child: Text(
              notice,
              textAlign: TextAlign.center,
              style: SigType.label.copyWith(color: p.textMuted),
            ),
          ),
          const SizedBox(height: 10),
        ],
        if (!done)
          SigButton(
            palette: p,
            label: _busy
                ? 'PLEASE WAIT…'
                : 'WATCH AD · ${dailyRewardText(rewards[widget.watched])}',
            colour: p.success,
            onPressed: _busy ? null : () => unawaited(_tap()),
          )
        else
          Text(
            'All collected today. Come back tomorrow.',
            textAlign: TextAlign.center,
            style: SigType.body.copyWith(color: p.text),
          ),
        const SizedBox(height: 10),
        SigButton.secondary(
          palette: p,
          label: 'CLOSE',
          onPressed: widget.onClose,
        ),
      ],
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({
    required this.palette,
    required this.reward,
    required this.collected,
    required this.next,
  });

  final SignaturePalette palette;
  final DailyReward reward;
  final bool collected;
  final bool next;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final text = dailyRewardText(reward);
    return Semantics(
      label: '$text, ${collected ? 'collected' : (next ? 'next' : 'later')}',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: next ? p.success : p.surfaceEdge,
            width: next ? 2.5 : 1.5,
          ),
        ),
        child: Column(
          children: [
            Text(
              collected ? 'DONE' : text,
              textAlign: TextAlign.center,
              maxLines: 2,
              style: SigType.label.copyWith(
                color: collected ? p.success : p.text,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// An original "energy screen": a small display with a play mark and a
/// charge bolt (unit space, −1…1).
void drawEnergyScreen(Canvas c, SignaturePalette p) {
  final ink = SigInk(c, p)
    ..glow(Offset.zero, 1, p.energyOf(0), 0.4)
    ..solid(SigInk.rr(-0.9, -0.66, 1.8, 1.24, 0.2), p.surfaceEdge)
    ..solid(SigInk.rr(-0.74, -0.5, 1.48, 0.92, 0.12), p.groove);
  ink
    ..solid(
      SigInk.poly(const [
        Offset(-0.3, -0.3),
        Offset(0.34, 0),
        Offset(-0.3, 0.3),
      ]),
      p.success,
    )
    ..solid(SigInk.rr(-0.36, 0.66, 0.72, 0.14, 0.06), p.accent);
}
