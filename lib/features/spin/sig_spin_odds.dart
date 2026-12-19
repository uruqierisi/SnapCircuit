import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/features/daily/sig_daily_sheet.dart';
import 'package:snap_circuit/game/economy/power_spin.dart';

/// Text for a Power Spin prize (odds list and result line).
String spinPrizeText(SpinPrize prize) => switch (prize) {
  SpinGift(:final reward) => dailyRewardText(reward),
  SpinLives(:final coinsIfFull) => 'Full lives (or $coinsIfFull coins)',
  SpinCrate(:final crate) =>
    'Energy Crate: ${crate.contents.map(dailyRewardText).join(' + ')}',
};

/// The published odds of every section.
class SigSpinOdds extends StatelessWidget {
  const SigSpinOdds({super.key, required this.palette, required this.wheel});

  final SignaturePalette palette;
  final PowerSpinConfig wheel;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'ODDS · EVERY SPIN PAYS · NO PURCHASE OR AD NEEDED',
          style: SigType.label.copyWith(color: p.textMuted, fontSize: 11),
        ),
        const SizedBox(height: 4),
        for (final (i, s) in wheel.sections.indexed)
          Row(
            children: [
              Expanded(
                child: Text(
                  spinPrizeText(s.prize),
                  style: SigType.body.copyWith(color: p.text, fontSize: 12),
                ),
              ),
              Text(
                '${(wheel.chance(i) * 100).toStringAsFixed(0)} %',
                style: SigType.label.copyWith(color: p.text, fontSize: 12),
              ),
            ],
          ),
      ],
    );
  }
}
