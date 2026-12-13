import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/features/daily/sig_daily_icons.dart';
import 'package:snap_circuit/game/economy/daily_reward.dart';
import 'package:snap_circuit/shared/signature/booster_label.dart';
import 'package:snap_circuit/shared/signature/sig_booster_art.dart';
import 'package:snap_circuit/shared/signature/sig_icons.dart';
import 'package:snap_circuit/shared/signature/sig_ink.dart';
import 'package:snap_circuit/shared/signature/sig_widgets.dart';

/// What the daily reward sheet shows, from real player state.
typedef SigDailySheetData = ({
  List<DailyReward> cycle,

  /// Rewards claimed in total.
  int claims,
  bool canClaim,
  int voltage,
  int window,
  int voltageBonus,
});

/// Text for a reward, e.g. "30 coins" or "1 × Hint".
String dailyRewardText(DailyReward r) => switch (r) {
  DailyCoins(:final amount) => '$amount coins',
  DailyBooster(:final booster, :final count) => '$count × ${booster.label}',
};

/// The daily reward (Phase 9, GDD §14): the 7-step cycle with today's
/// step, what was already collected, and the Voltage Streak. One claim
/// per day; only the first tap counts, so a double tap cannot claim
/// twice. A missed day never resets the cycle.
class SigDailySheet extends StatefulWidget {
  const SigDailySheet({
    required this.palette,
    required this.data,
    required this.onClaim,
    required this.onClose,
    super.key,
  });

  final SignaturePalette palette;
  final SigDailySheetData data;
  final VoidCallback onClaim;
  final VoidCallback onClose;

  @override
  State<SigDailySheet> createState() => _SigDailySheetState();
}

class _SigDailySheetState extends State<SigDailySheet> {
  bool _claimed = false;

  void _claim() {
    if (_claimed) return;
    setState(() => _claimed = true);
    widget.onClaim();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final d = widget.data;
    final n = d.cycle.length;
    // Today's step: the one to claim, or the one claimed today.
    final today = d.canClaim ? d.claims % n : (d.claims - 1) % n;
    final ready = d.canClaim && !_claimed;
    return SigSheetFrame(
      palette: p,
      children: [
        Text('DAILY REWARD', style: SigType.label.copyWith(color: p.textMuted)),
        const SizedBox(height: 2),
        Text(
          'DAY ${today + 1} OF $n',
          style: SigType.headline.copyWith(color: p.text, fontSize: 26),
        ),
        const SizedBox(height: 12),
        for (final row in [
          [for (var i = 0; i < 4 && i < n; i++) i],
          [for (var i = 4; i < n; i++) i],
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                for (final (k, i) in row.indexed) ...[
                  if (k > 0) const SizedBox(width: 8),
                  Expanded(
                    child: _Step(
                      palette: p,
                      day: i + 1,
                      reward: d.cycle[i],
                      collected: i < today || (i == today && !ready),
                      today: i == today,
                    ),
                  ),
                ],
              ],
            ),
          ),
        Text(
          'A missed day never resets your progress.',
          textAlign: TextAlign.center,
          style: SigType.body.copyWith(color: p.textMuted),
        ),
        const SizedBox(height: 14),
        _Voltage(palette: p, data: d),
        const SizedBox(height: 16),
        SigButton(
          palette: p,
          label: ready
              ? 'CLAIM ${dailyRewardText(d.cycle[today]).toUpperCase()}'
              : 'CLAIMED · BACK TOMORROW',
          onPressed: ready ? _claim : null,
          colour: p.success,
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
    required this.day,
    required this.reward,
    required this.collected,
    required this.today,
  });

  final SignaturePalette palette;
  final int day;
  final DailyReward reward;
  final bool collected;
  final bool today;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final text = dailyRewardText(reward);
    return Semantics(
      label:
          'Day $day, $text${collected ? ', collected' : ''}'
          '${today && !collected ? ', today' : ''}',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        decoration: BoxDecoration(
          color: today ? p.surfaceHigh : p.backgroundTop,
          borderRadius: BorderRadius.circular(SigRadii.chip),
          border: Border.all(
            color: today ? p.accent : p.surfaceEdge,
            width: today ? 2.5 : 1,
          ),
        ),
        child: Opacity(
          opacity: collected && !today ? 0.55 : 1,
          child: Column(
            children: [
              Text(
                'DAY $day',
                style: SigType.label.copyWith(color: p.textMuted, fontSize: 10),
              ),
              const SizedBox(height: 4),
              SizedBox(
                height: 30,
                child: collected
                    ? SigArt(
                        size: 28,
                        draw: (c) => SigDailyIcons.check(c, p.success),
                      )
                    : SigArt(
                        size: 30,
                        draw: (c) => switch (reward) {
                          DailyCoins() => SigIcons.coin(c, p),
                          DailyBooster(:final booster) => SigBoosterArt.paint(
                            c,
                            p,
                            booster,
                          ),
                        },
                      ),
              ),
              const SizedBox(height: 4),
              FittedBox(
                child: Text(switch (reward) {
                  DailyCoins(:final amount) => '$amount',
                  DailyBooster(:final booster) => booster.label,
                }, style: SigType.label.copyWith(color: p.text)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Voltage extends StatelessWidget {
  const _Voltage({required this.palette, required this.data});

  final SignaturePalette palette;
  final SigDailySheetData data;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final d = data;
    return Semantics(
      label:
          'Voltage streak ${d.voltage} of ${d.window}. Light all ${d.window} '
          'within ${d.window} days for ${d.voltageBonus} bonus coins.',
      excludeSemantics: true,
      child: Column(
        children: [
          Text(
            'VOLTAGE STREAK  ${d.voltage}/${d.window}',
            style: SigType.label.copyWith(color: p.text),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < d.window; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: SigArt(
                    size: 26,
                    draw: (c) =>
                        SigDailyIcons.bolt(c, p, lit: i < d.voltage ? 1 : 0),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Active days in the last ${d.window} light a bolt. '
            'Light all ${d.window} for +${d.voltageBonus} coins.',
            textAlign: TextAlign.center,
            style: SigType.body.copyWith(color: p.textMuted, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

/// The bottom-sheet surface shared by the daily sheets.
class SigSheetFrame extends StatelessWidget {
  const SigSheetFrame({
    required this.palette,
    required this.children,
    super.key,
  });

  final SignaturePalette palette;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.fromLTRB(
      20,
      16,
      20,
      16 + MediaQuery.paddingOf(context).bottom,
    ),
    decoration: BoxDecoration(
      color: palette.surface,
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(SigRadii.sheet),
      ),
      border: Border(top: BorderSide(color: palette.surfaceEdge, width: 2)),
    ),
    child: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    ),
  );
}
