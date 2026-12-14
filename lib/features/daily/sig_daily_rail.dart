import 'package:flutter/material.dart';
import 'package:snap_circuit/app/art/art_rasters.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/features/daily/sig_daily_icons.dart';
import 'package:snap_circuit/features/daily/sig_rail_button.dart';
import 'package:snap_circuit/shared/signature/sig_ink.dart';

/// What the Home daily entry points show.
typedef SigDailyRailData = ({
  bool rewardReady,
  bool challengeOpen,

  /// Lit Voltage Streak bolts and the window.
  int voltage,
  int window,
});

/// The daily entry points on Home (Phase 9): the daily reward and the
/// daily challenge, as round buttons over the lab. A dot marks something
/// waiting; nothing nags or counts down.
class SigDailyRail extends StatelessWidget {
  const SigDailyRail({
    required this.palette,
    required this.data,
    required this.onReward,
    required this.onChallenge,
    super.key,
  });

  final SignaturePalette palette;
  final SigDailyRailData data;
  final VoidCallback onReward;
  final VoidCallback onChallenge;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final d = data;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SigRailButton(
          palette: p,
          label: 'DAILY',
          semantics: d.rewardReady
              ? 'Daily reward, ready to claim'
              : 'Daily reward, claimed today',
          dot: d.rewardReady,
          draw: (c) {
            if (!paintUnitImage(c, iconRasters.of(IconArt.dailyGift))) {
              SigDailyIcons.gift(c, p);
            }
          },
          onTap: onReward,
        ),
        const SizedBox(height: 10),
        SigRailButton(
          palette: p,
          label: 'CHALLENGE',
          semantics: d.challengeOpen
              ? "Daily challenge, today's reward available"
              : 'Daily challenge, completed today',
          dot: d.challengeOpen,
          draw: (c) => SigDailyIcons.bolt(c, p),
          onTap: onChallenge,
        ),
        const SizedBox(height: 6),
        Semantics(
          label: 'Voltage streak ${d.voltage} of ${d.window}',
          excludeSemantics: true,
          child: _VoltageChip(palette: p, voltage: d.voltage),
        ),
      ],
    );
  }
}

class _VoltageChip extends StatelessWidget {
  const _VoltageChip({required this.palette, required this.voltage});

  final SignaturePalette palette;
  final int voltage;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(4, 2, 8, 2),
    decoration: BoxDecoration(
      color: palette.surface.withValues(alpha: 0.94),
      borderRadius: BorderRadius.circular(SigRadii.chip),
      border: Border.all(color: palette.surfaceEdge),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SigArt(
          size: 16,
          draw: (c) => SigDailyIcons.bolt(c, palette, lit: voltage > 0 ? 1 : 0),
        ),
        const SizedBox(width: 2),
        Text(
          '$voltage',
          style: SigType.label.copyWith(color: palette.text, fontSize: 12),
        ),
      ],
    ),
  );
}
