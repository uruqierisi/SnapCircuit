import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/services/audio/sig_feedback.dart';
import 'package:snap_circuit/shared/signature/sig_layers.dart';
import 'package:snap_circuit/shared/signature/sig_widgets.dart';

/// Design-only audio and haptics preview: every Concept D feedback moment
/// on one board, with the haptic that accompanies it. The sounds are the
/// original synthesised set in `assets/audio/sfx/` (D-053).
class SigSoundBoard extends StatelessWidget {
  const SigSoundBoard({
    required this.palette,
    required this.feedback,
    super.key,
  });

  final SignaturePalette palette;
  final SigFeedback feedback;

  static String describe(SigSound s) => switch (s) {
    SigSound.tap => 'Touch-down tick',
    SigSound.rotate => 'Tile rotation',
    SigSound.snap => 'Magnetic snap',
    SigSound.connect => 'Electrical connection',
    SigSound.junction => 'Junction spark',
    SigSound.disconnect => 'Circuit disconnection',
    SigSound.deviceOn => 'Device activation',
    SigSound.wrong => 'Short circuit / wrong channel',
    SigSound.invalid => 'Locked tile tap',
    SigSound.booster => 'Booster selection',
    SigSound.victory => 'Level completion',
    SigSound.failure => 'Out of moves',
    SigSound.star => 'Star reward',
    SigSound.coin => 'Coin reward',
    SigSound.heartLoss => 'Heart loss',
    SigSound.retry => 'Retry',
    SigSound.ui => 'Interface button',
    SigSound.victoryHard => 'Hard level completion',
    SigSound.victorySuperHard => 'Super Hard level completion',
    SigSound.movesGain => 'Moves recovered',
    SigSound.deliveryBelt => 'Delivery machine belt',
    SigSound.pylonCharge => 'Journey pylon charging',
    SigSound.pylonBurst => 'Journey pylon burst',
    SigSound.labSwitch => 'Discovery Lab switch',
    SigSound.labLamp => 'Lab: lamp on',
    SigSound.labFan => 'Lab: fan spin-up',
    SigSound.labGenerator => 'Lab: generator charge',
    SigSound.labRobot => 'Lab: robot wakes',
    SigSound.connectLong => 'Long connection arrives',
    SigSound.powerSurge => 'Power surge (several devices)',
    SigSound.circuitComplete => 'Circuit complete',
    SigSound.momentPerfect => 'PERFECT CIRCUIT!',
    SigSound.momentOvercharged => 'OVERCHARGED!',
    SigSound.momentAccent => 'Victory achievement',
    _ => '${s.device?.label ?? 'Device'} voice',
  };

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Stack(
      children: [
        Positioned.fill(child: SigBackdrop(palette: p)),
        SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 80),
            children: [
              SigHeading(palette: p, text: 'SOUND & HAPTICS PREVIEW'),
              const SizedBox(height: 6),
              Text(
                'Design only. Tap a row to play it with its haptic.',
                style: SigType.body.copyWith(color: p.textMuted),
              ),
              const SizedBox(height: 12),
              for (final s in SigSound.values)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Material(
                    color: p.surface,
                    borderRadius: BorderRadius.circular(SigRadii.panel),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(SigRadii.panel),
                      onTap: () => feedback.play(s),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.play_arrow_rounded, color: p.accent),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                describe(s),
                                style: SigType.body.copyWith(
                                  color: p.text,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Text(
                              s.haptic.name.toUpperCase(),
                              style: SigType.label.copyWith(color: p.textMuted),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
