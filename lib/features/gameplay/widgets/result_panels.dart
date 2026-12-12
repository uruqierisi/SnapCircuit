import 'dart:async';

import 'package:flutter/material.dart';

import 'package:snap_circuit/app/theme/app_typography.dart';
import 'package:snap_circuit/app/theme/snap_colors.dart';
import 'package:snap_circuit/app/theme/tokens/dimensions.dart';
import 'package:snap_circuit/features/gameplay/widgets/hud_icons.dart';
import 'package:snap_circuit/features/gameplay/widgets/result_card.dart';
import 'package:snap_circuit/game/board/device_painter.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';

/// "LEVEL COMPLETE": stars land one by one, then the reward that was
/// already saved (GDD §7). Tapping anywhere skips to the end.
class VictoryPanel extends StatefulWidget {
  const VictoryPanel({
    required this.stars,
    required this.coins,
    required this.devices,
    required this.movesUsed,
    required this.moveBudget,
    required this.onNext,
    required this.onReplay,
    this.coinKey,
    this.onRevealed,
    super.key,
  });

  static const Key nextKey = Key('victory.next');
  static const Key replayKey = Key('victory.replay');
  static const Key starsKey = Key('victory.stars');

  final int stars;

  /// Coins actually granted by the settlement (0 on a replay).
  final int coins;
  final List<Receiver> devices;
  final int movesUsed;
  final int moveBudget;
  final VoidCallback? onNext;
  final VoidCallback onReplay;

  /// Marks the reward coin, where the coin flight starts.
  final Key? coinKey;

  /// Called once, when the stars have landed (or the reveal was skipped).
  final VoidCallback? onRevealed;

  @override
  State<VictoryPanel> createState() => _VictoryPanelState();
}

class _VictoryPanelState extends State<VictoryPanel>
    with SingleTickerProviderStateMixin {
  late final AnimationController _reveal = AnimationController(vsync: this);
  bool _revealed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_reveal.isAnimating || _reveal.isCompleted) return;
    final reduce = MediaQuery.disableAnimationsOf(context);
    _reveal.duration = Motion.resolve(
      Motion.standard + Motion.starStagger * 3 + Motion.emphasized,
      reduceMotion: reduce,
    );
    unawaited(_reveal.forward().whenComplete(_done));
  }

  void _done() {
    if (_revealed || !mounted) return;
    _revealed = true;
    widget.onRevealed?.call();
  }

  void _skip() {
    if (_reveal.isCompleted) return;
    _reveal.value = 1;
    _done();
  }

  @override
  void dispose() {
    _reveal.dispose();
    super.dispose();
  }

  /// Progress 0..1 of star [i] within the reveal timeline.
  double _starT(int i) {
    final total = _reveal.duration?.inMicroseconds ?? 0;
    if (total == 0) return 1;
    final start =
        (Motion.standard + Motion.starStagger * i).inMicroseconds / total;
    final span = Motion.emphasized.inMicroseconds / total;
    return ((_reveal.value - start) / span).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.snapColors;
    return ResultCard(
      accent: c.primary,
      title: 'LEVEL COMPLETE',
      subtitle:
          '${widget.devices.length}/${widget.devices.length} '
          'DEVICES POWERED',
      onBarrierTap: _skip,
      children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _skip,
          child: AnimatedBuilder(
            animation: _reveal,
            builder: (context, _) => Semantics(
              key: VictoryPanel.starsKey,
              label: '${widget.stars} of 3 stars',
              excludeSemantics: true,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [for (var i = 0; i < 3; i++) _star(i, c)],
              ),
            ),
          ),
        ),
        const SizedBox(height: Space.md),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            ResultStat(
              label: 'MOVES',
              value: '${widget.movesUsed}/${widget.moveBudget}',
            ),
            Semantics(
              label: widget.coins > 0
                  ? '${widget.coins} coins earned'
                  : 'No new coins',
              excludeSemantics: true,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CoinIcon(key: widget.coinKey),
                  const SizedBox(width: Space.xs),
                  Text(
                    widget.coins > 0 ? '+${widget.coins}' : 'NO NEW COINS',
                    style: widget.coins > 0
                        ? AppTypography.numeral.copyWith(
                            fontSize: HudTokens.coinNumeral,
                            color: c.textPrimary,
                          )
                        : AppTypography.hudLabel.copyWith(color: c.textMuted),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: Space.lg),
        Row(
          children: [
            Expanded(
              child: ResultSecondary(
                key: VictoryPanel.replayKey,
                label: 'Replay',
                onPressed: widget.onReplay,
              ),
            ),
            if (widget.onNext != null) ...[
              const SizedBox(width: Space.sm),
              Expanded(
                flex: 2,
                child: ResultPrimary(
                  key: VictoryPanel.nextKey,
                  label: 'Next level',
                  onPressed: widget.onNext,
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _star(int i, SnapColors c) {
    final t = _starT(i);
    final earned = i < widget.stars;
    // Lands with a short overshoot; unearned stars just fade in.
    final scale = earned
        ? (t < 0.6 ? t / 0.6 * 1.2 : 1.2 - 0.2 * ((t - 0.6) / 0.4))
        : 1.0;
    return Padding(
      padding: EdgeInsets.only(bottom: i == 1 ? Space.sm : 0),
      child: Opacity(
        opacity: earned ? (t > 0 ? 1 : 0) : 0.3 + 0.7 * t,
        child: Transform.scale(
          scale: scale,
          child: Icon(
            Icons.star_rounded,
            size: i == 1 ? HudTokens.panelIcon : HudTokens.panelIcon * 0.82,
            color: earned ? c.reward : c.textMuted.withValues(alpha: 0.3),
          ),
        ),
      ),
    );
  }
}

/// "OUT OF MOVES": the card alone costs nothing; retrying finalises the
/// failure (one life) and starts a fresh attempt (GDD §8).
class OutOfMovesPanel extends StatelessWidget {
  const OutOfMovesPanel({
    required this.devices,
    required this.powered,
    required this.lives,
    required this.onRetry,
    super.key,
  });

  static const Key retryKey = Key('outOfMoves.retry');

  final List<Receiver> devices;

  /// Receiver ids powered when the moves ran out.
  final Set<String> powered;
  final int lives;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final c = context.snapColors;
    final count = devices.where((d) => powered.contains(d.id)).length;
    return ResultCard(
      accent: c.danger,
      title: 'OUT OF MOVES',
      subtitle: '$count OF ${devices.length} DEVICES POWERED',
      children: [
        Semantics(
          label: '$count of ${devices.length} devices powered',
          excludeSemantics: true,
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: Space.sm,
            children: [
              for (final d in devices)
                TerminalIcon(
                  art: DeviceArt(d.kind),
                  channel: d.channel.value,
                  powered: powered.contains(d.id),
                ),
            ],
          ),
        ),
        const SizedBox(height: Space.md),
        Text(
          'Retrying uses 1 life · '
          '$lives ${lives == 1 ? 'life' : 'lives'} left',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: Space.md),
        ResultPrimary(key: retryKey, label: 'Retry level', onPressed: onRetry),
      ],
    );
  }
}

/// No lives: a live countdown to the next heart; never a forced purchase.
class NoLivesPanel extends StatelessWidget {
  const NoLivesPanel({
    required this.millisUntilNext,
    required this.onRetry,
    super.key,
  });

  final int? millisUntilNext;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final c = context.snapColors;
    final ms = millisUntilNext ?? 0;
    final m = (ms ~/ 60000).toString().padLeft(2, '0');
    final s = ((ms ~/ 1000) % 60).toString().padLeft(2, '0');
    return ResultCard(
      accent: c.danger,
      title: 'OUT OF LIVES',
      subtitle: 'NEXT LIFE IN $m:$s',
      dim: true,
      children: [
        Text(
          'Lives refill over time, even while the game is closed.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: Space.md),
        ResultPrimary(label: 'Play', onPressed: onRetry),
      ],
    );
  }
}
