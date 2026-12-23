import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/features/ads/power_charge/power_charge_phase.dart';
import 'package:snap_circuit/game/economy/daily_reward.dart';
import 'package:snap_circuit/shared/signature/sig_button.dart';

/// The POWER CHARGE controls (Phase 18E): close, title, explanation and
/// coin meter at the top; the three milestones, the status line, the one
/// action and the reset time at the bottom.
class SigPowerChargeChrome extends StatelessWidget {
  const SigPowerChargeChrome({
    required this.phase,
    required this.milestones,
    required this.shown,
    required this.meter,
    required this.untilReset,
    required this.onWatch,
    required this.onClose,
    this.simulated = false,
    this.next,
    super.key,
  });

  static const String title = 'POWER CHARGE';
  static const String explanation =
      'Watch optional videos to charge the generator and earn rewards.';

  final PowerChargePhase phase;
  final List<List<DailyReward>> milestones;

  /// Chambers shown as charged (lags the save while the charge animates).
  final int shown;

  /// The chamber the next video charges (null when all are charged).
  final int? next;
  final Widget meter;
  final Duration untilReset;
  final VoidCallback onWatch;
  final VoidCallback onClose;

  /// A QA build's simulated provider: say so on screen.
  final bool simulated;

  static const SignaturePalette _p = SignaturePalette.darkMode;

  @override
  Widget build(BuildContext context) {
    const p = _p;
    final message = phase.message;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _CloseButton(
                  onTap: phase == PowerChargePhase.rewardPending
                      ? null
                      : onClose,
                ),
                const SizedBox(width: 8),
                Expanded(child: _heading(p)),
                const SizedBox(width: 8),
                meter,
              ],
            ),
            // Compiled out of release builds, which have no simulated ads.
            if (!kReleaseMode && simulated)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                // One line on the narrowest phones.
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: _Tag(
                    text: 'QA BUILD · SIMULATED VIDEOS · NOT REAL ADS',
                    colour: p.warning,
                  ),
                ),
              ),
            const Spacer(),
            Row(
              children: [
                for (var i = 0; i < milestones.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(
                    child: _Milestone(
                      index: i,
                      rewards: milestones[i],
                      done: i < shown,
                      next: i == next,
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 10),
            if (message != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  message,
                  textAlign: TextAlign.center,
                  style: SigType.body.copyWith(color: p.text),
                ),
              ),
            _action(p),
            const SizedBox(height: 8),
            Semantics(
              liveRegion: false,
              child: Text(
                'Resets in ${hms(untilReset)}',
                style: SigType.label.copyWith(color: p.textMuted),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _heading(SignaturePalette p) => Column(
    children: [
      FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          title,
          style: SigType.headline.copyWith(
            color: p.text,
            fontSize: 30,
            shadows: [Shadow(color: p.energyOf(0), blurRadius: 16)],
          ),
        ),
      ),
      const SizedBox(height: 2),
      Text(
        explanation,
        textAlign: TextAlign.center,
        style: SigType.body.copyWith(color: p.textMuted, fontSize: 13),
      ),
    ],
  );

  Widget _action(SignaturePalette p) {
    if (phase == PowerChargePhase.complete) {
      return SigButton.secondary(palette: p, label: 'DONE', onPressed: onClose);
    }
    final retry = phase.canWatch && phase != PowerChargePhase.ready;
    final label = switch (phase) {
      PowerChargePhase.loading => 'LOADING…',
      PowerChargePhase.showing ||
      PowerChargePhase.rewardPending ||
      PowerChargePhase.charging => 'CHARGING…',
      _ when retry => 'TRY AGAIN',
      _ => 'WATCH VIDEO  ·  CHARGE ${(next ?? 0) + 1}',
    };
    return SigButton(
      palette: p,
      label: label,
      icon: Icon(Icons.play_arrow_rounded, color: p.onAccent),
      colour: p.success,
      onPressed: phase.canWatch && next != null ? onWatch : null,
    );
  }

  /// `HH:MM:SS`, never negative.
  static String hms(Duration d) {
    final s = d.isNegative ? Duration.zero : d;
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(s.inHours)}:${two(s.inMinutes % 60)}:'
        '${two(s.inSeconds % 60)}';
  }
}

/// One chamber's milestone card: its rewards and whether it is charged.
class _Milestone extends StatelessWidget {
  const _Milestone({
    required this.index,
    required this.rewards,
    required this.done,
    required this.next,
  });

  final int index;
  final List<DailyReward> rewards;
  final bool done;
  final bool next;

  @override
  Widget build(BuildContext context) {
    const p = SigPowerChargeChrome._p;
    final edge = done ? p.gold : (next ? p.energyOf(0) : p.surfaceEdge);
    final state = done ? 'charged' : (next ? 'next' : 'locked');
    return Semantics(
      label: 'Charge ${index + 1}, ${_spoken()}, $state',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        decoration: BoxDecoration(
          color: p.surface.withValues(alpha: done ? 0.92 : 0.8),
          borderRadius: BorderRadius.circular(SigRadii.chip),
          border: Border.all(color: edge, width: done || next ? 2 : 1),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              done ? 'CHARGED' : 'CHARGE ${index + 1}',
              style: SigType.label.copyWith(
                color: done ? p.gold : p.textMuted,
                fontSize: 11,
              ),
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final r in rewards) _Reward(reward: r, dim: !done),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _spoken() => rewards
      .map(
        (r) => switch (r) {
          DailyCoins(:final amount) => '$amount coins',
          DailyBooster(:final booster, :final count) =>
            '$count ${booster.name}',
        },
      )
      .join(' and ');
}

class _Reward extends StatelessWidget {
  const _Reward({required this.reward, required this.dim});

  final DailyReward reward;
  final bool dim;

  @override
  Widget build(BuildContext context) {
    const p = SigPowerChargeChrome._p;
    final (art, text) = switch (reward) {
      DailyCoins(:final amount) => ('coin', '$amount'),
      DailyBooster(:final booster, :final count) => (
        'booster_${booster.name}',
        '×$count',
      ),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image(
            image: ResizeImage(AssetImage(ArtAssets.reward(art)), width: 96),
            width: 26,
            height: 26,
          ),
          const SizedBox(width: 2),
          Text(
            text,
            style: SigType.label.copyWith(
              color: dim ? p.text.withValues(alpha: 0.85) : p.text,
              fontSize: 15,
            ),
          ),
        ],
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.text, required this.colour});

  final String text;
  final Color colour;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: SigPowerChargeChrome._p.casing.withValues(alpha: 0.85),
      borderRadius: BorderRadius.circular(SigRadii.chip),
      border: Border.all(color: colour),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      child: Text(
        text,
        style: SigType.label.copyWith(color: colour, fontSize: 11),
      ),
    ),
  );
}

class _CloseButton extends StatelessWidget {
  const _CloseButton({required this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    const p = SigPowerChargeChrome._p;
    return Semantics(
      button: true,
      label: 'Close',
      excludeSemantics: true,
      child: Material(
        color: p.surface.withValues(alpha: 0.8),
        shape: CircleBorder(side: BorderSide(color: p.surfaceEdge, width: 1.5)),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox.square(
            dimension: 48,
            child: Icon(Icons.close_rounded, color: p.text),
          ),
        ),
      ),
    );
  }
}
