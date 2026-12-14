import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/game/board/sig_device_art.dart';
import 'package:snap_circuit/shared/signature/sig_hud.dart';
import 'package:snap_circuit/shared/signature/sig_icons.dart';
import 'package:snap_circuit/shared/signature/sig_ink.dart';
import 'package:snap_circuit/shared/signature/sig_widgets.dart';

/// The victory panel's row parts: powered devices, a stat and Replay.
class SigVictoryDevices extends StatelessWidget {
  const SigVictoryDevices({
    required this.palette,
    required this.goals,
    required this.time,
    super.key,
  });

  final SignaturePalette palette;
  final List<SigGoal> goals;
  final double time;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      children: [
        for (final g in goals.take(6))
          SigDeviceView(
            palette: palette,
            size: goals.length > 4 ? 34 : 42,
            state: SigDeviceState(
              device: g.device,
              channel: g.channel,
              lit: 1,
              time: time,
              badge: false,
            ),
          ),
      ],
    ),
  );
}

class SigVictoryStat extends StatelessWidget {
  const SigVictoryStat({
    required this.palette,
    required this.label,
    required this.value,
    super.key,
  });

  final SignaturePalette palette;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.end,
    children: [
      Text(label, style: SigType.label.copyWith(color: palette.textMuted)),
      Text(
        value,
        style: SigType.counter.copyWith(color: palette.text, fontSize: 24),
      ),
    ],
  );
}

class SigReplayButton extends StatelessWidget {
  const SigReplayButton({
    required this.palette,
    required this.onTap,
    super.key,
  });

  final SignaturePalette palette;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    button: true,
    label: 'Replay',
    excludeSemantics: true,
    child: GestureDetector(
      onTap: onTap,
      child: Container(
        width: 58,
        height: 54,
        decoration: BoxDecoration(
          color: palette.surfaceHigh,
          borderRadius: BorderRadius.circular(SigRadii.button),
          border: Border.all(color: palette.surfaceEdge, width: 2),
        ),
        child: SigArt(size: 26, draw: (c) => SigIcons.replay(c, palette.text)),
      ),
    ),
  );
}
