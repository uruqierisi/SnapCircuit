import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/features/journey/sig_journey_art.dart';
import 'package:snap_circuit/game/board/sig_device_art.dart';
import 'package:snap_circuit/game/economy/daily_reward.dart';
import 'package:snap_circuit/game/economy/journey_rewards.dart';
import 'package:snap_circuit/game/progression/player_journey.dart';
import 'package:snap_circuit/shared/signature/booster_label.dart';
import 'package:snap_circuit/shared/signature/sig_booster_art.dart';
import 'package:snap_circuit/shared/signature/sig_icons.dart';
import 'package:snap_circuit/shared/signature/sig_ink.dart';
import 'package:snap_circuit/shared/signature/sig_pressable.dart';
import 'package:snap_circuit/shared/signature/sig_widgets.dart';

/// One Journey Rewards row: the power line, the node terminal, the level,
/// what it pays, and its state (Phase 17, D-072). Rows have a fixed
/// [extent] so the track can jump to any of 1,000 nodes without building
/// the ones in between.
class SigJourneyNode extends StatelessWidget {
  const SigJourneyNode({
    required this.palette,
    required this.node,
    required this.state,
    required this.lineBelowLit,
    required this.lineAboveLit,
    this.onClaim,
    this.current = false,
    super.key,
  });

  static const double extent = 104;

  final SignaturePalette palette;
  final JourneyReward node;
  final JourneyNodeState state;
  final bool lineBelowLit;
  final bool lineAboveLit;

  /// Claims this node; null unless it is claimable.
  final VoidCallback? onClaim;

  /// The player's next node: highlighted.
  final bool current;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final major = node.tier.index >= JourneyTier.sector.index;
    final size = switch (node.tier) {
      JourneyTier.checkpoint => 34.0,
      JourneyTier.booster => 44.0,
      JourneyTier.sector => 56.0,
      JourneyTier.world => 68.0,
    };
    return SizedBox(
      height: extent,
      child: Row(
        children: [
          SizedBox(
            width: 64,
            child: Text(
              'LV ${node.level}',
              textAlign: TextAlign.right,
              style: SigType.label.copyWith(
                color: current ? p.accent : p.textMuted,
                fontSize: major ? 13 : 11,
              ),
            ),
          ),
          SizedBox(
            width: 84,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned.fill(
                  child: Column(
                    children: [
                      Expanded(
                        child: _Line(palette: p, lit: lineAboveLit),
                      ),
                      Expanded(
                        child: _Line(palette: p, lit: lineBelowLit),
                      ),
                    ],
                  ),
                ),
                if (state == JourneyNodeState.claimable &&
                    !MediaQuery.disableAnimationsOf(context))
                  SigClock(builder: (_, t) => _art(p, size, t))
                else
                  _art(p, size, 0),
              ],
            ),
          ),
          Expanded(
            child: _Card(
              palette: p,
              node: node,
              state: state,
              onClaim: onClaim,
              current: current,
            ),
          ),
        ],
      ),
    );
  }
}

extension on SigJourneyNode {
  Widget _art(SignaturePalette p, double size, double t) => SigArt(
    size: size,
    draw: (c) => SigJourneyArt.node(c, p, node.tier, state, t: t),
  );
}

class _Line extends StatelessWidget {
  const _Line({required this.palette, required this.lit});

  final SignaturePalette palette;
  final bool lit;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _LinePainter(palette, lit),
    child: const SizedBox.expand(),
  );
}

class _LinePainter extends CustomPainter {
  _LinePainter(this.p, this.lit);

  final SignaturePalette p;
  final bool lit;

  @override
  void paint(Canvas canvas, Size size) =>
      SigJourneyArt.line(canvas, size, p, lit: lit);

  @override
  bool shouldRepaint(_LinePainter old) => old.lit != lit || old.p != p;
}

class _Card extends StatelessWidget {
  const _Card({
    required this.palette,
    required this.node,
    required this.state,
    required this.onClaim,
    required this.current,
  });

  final SignaturePalette palette;
  final JourneyReward node;
  final JourneyNodeState state;
  final VoidCallback? onClaim;
  final bool current;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final device = node.device;
    final status = switch (state) {
      JourneyNodeState.locked => 'LOCKED',
      JourneyNodeState.claimable => 'READY',
      JourneyNodeState.claimed => 'CLAIMED',
      JourneyNodeState.legacy => 'REACHED EARLIER',
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 8, 12, 8),
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 6, 8, 6),
        decoration: BoxDecoration(
          color: p.surface.withValues(alpha: 0.96),
          borderRadius: BorderRadius.circular(SigRadii.button),
          border: Border.all(
            color: state == JourneyNodeState.claimable || current
                ? p.accent
                : p.surfaceEdge,
            width: state == JourneyNodeState.claimable ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            if (device != null) ...[
              SigDeviceView(
                palette: p,
                size: 36,
                state: SigDeviceState(
                  device: device,
                  channel: 0,
                  lit: state == JourneyNodeState.locked ? 0 : 1,
                  badge: false,
                ),
              ),
              const SizedBox(width: 6),
            ],
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 2,
                    children: [
                      for (final r in node.contents)
                        SigRewardChip(palette: p, reward: r),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    device != null
                        ? 'NEW DEVICE · ${device.label.toUpperCase()}'
                        : status,
                    style: SigType.label.copyWith(
                      color: p.textMuted,
                      fontSize: 10,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            if (onClaim case final claim?)
              Semantics(
                button: true,
                label: 'Claim level ${node.level} reward',
                excludeSemantics: true,
                child: SigPressable(
                  onTap: claim,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: p.success,
                      borderRadius: BorderRadius.circular(SigRadii.chip),
                    ),
                    child: Text(
                      'CLAIM',
                      style: SigType.label.copyWith(color: p.onAccent),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A reward as an icon and amount, e.g. a coin and "60", or a Hint and
/// "×1". Shared by Journey Rewards, the Power Spin and offers.
class SigRewardChip extends StatelessWidget {
  const SigRewardChip({
    required this.palette,
    required this.reward,
    this.size = 20,
    super.key,
  });

  final SignaturePalette palette;
  final DailyReward reward;
  final double size;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final (draw, text, label) = switch (reward) {
      DailyCoins(:final amount) => (
        (Canvas c) => SigIcons.coin(c, p),
        '$amount',
        '$amount coins',
      ),
      DailyBooster(:final booster, :final count) => (
        (Canvas c) => SigBoosterArt.paint(c, p, booster),
        '×$count',
        '$count ${booster.label}',
      ),
    };
    return Semantics(
      label: label,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SigArt(size: size, draw: draw),
          const SizedBox(width: 2),
          Text(
            text,
            style: SigType.label.copyWith(color: p.text, fontSize: size * 0.65),
          ),
        ],
      ),
    );
  }
}
