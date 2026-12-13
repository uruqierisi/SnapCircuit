import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/features/daily/sig_daily_icons.dart';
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
        _RailButton(
          palette: p,
          label: 'DAILY',
          semantics: d.rewardReady
              ? 'Daily reward, ready to claim'
              : 'Daily reward, claimed today',
          dot: d.rewardReady,
          draw: (c) => SigDailyIcons.gift(c, p),
          onTap: onReward,
        ),
        const SizedBox(height: 10),
        _RailButton(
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

class _RailButton extends StatelessWidget {
  const _RailButton({
    required this.palette,
    required this.label,
    required this.semantics,
    required this.dot,
    required this.draw,
    required this.onTap,
  });

  final SignaturePalette palette;
  final String label;
  final String semantics;
  final bool dot;
  final void Function(Canvas) draw;
  final VoidCallback onTap;

  static const double size = 56;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Semantics(
      button: true,
      label: semantics,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Column(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: size,
                  height: size,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: p.surface,
                    shape: BoxShape.circle,
                    border: Border.all(color: p.accent, width: 2.5),
                    boxShadow: [
                      BoxShadow(
                        color: p.shadow,
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: SigArt(size: size, draw: draw),
                ),
                if (dot)
                  Positioned(
                    right: 0,
                    top: 0,
                    child: Container(
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        color: p.danger,
                        shape: BoxShape.circle,
                        border: Border.all(color: p.surface, width: 2.5),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 3),
            _Label(palette: p, text: label),
          ],
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label({required this.palette, required this.text});

  final SignaturePalette palette;
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
    decoration: BoxDecoration(
      color: palette.surface.withValues(alpha: 0.94),
      borderRadius: BorderRadius.circular(SigRadii.chip),
    ),
    child: Text(
      text,
      style: SigType.label.copyWith(color: palette.text, fontSize: 10),
    ),
  );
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
