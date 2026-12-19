import 'dart:async';

import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/features/daily/sig_daily_sheet.dart';
import 'package:snap_circuit/features/spin/sig_spin_motion.dart';
import 'package:snap_circuit/features/spin/sig_spin_odds.dart';
import 'package:snap_circuit/game/economy/power_spin.dart';
import 'package:snap_circuit/shared/signature/sig_button.dart';

/// The generator's controls (Phase 18C): close, the title, the coin
/// meter and the REWARDS & ODDS panel at the top; the one primary action
/// and the next-free-spin time at the bottom. The odds stay one tap away
/// and list every section's exact probability.
class SigSpinChrome extends StatelessWidget {
  const SigSpinChrome({
    required this.wheel,
    required this.phase,
    required this.meter,
    required this.untilNext,
    required this.onSpin,
    required this.onSkip,
    required this.onCollect,
    required this.onClose,
    super.key,
  });

  final PowerSpinConfig wheel;
  final SpinPhase phase;
  final Widget meter;
  final Duration Function() untilNext;
  final VoidCallback onSpin;
  final VoidCallback onSkip;
  final VoidCallback onCollect;
  final VoidCallback onClose;

  static const SignaturePalette _p = SignaturePalette.darkMode;

  @override
  Widget build(BuildContext context) {
    const p = _p;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 14),
        child: Column(
          children: [
            Row(
              children: [
                _Round(
                  icon: Icons.close_rounded,
                  label: 'Close',
                  onTap: phase == SpinPhase.collecting ? null : onClose,
                ),
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      children: [
                        Text(
                          'DAILY GENERATOR',
                          style: SigType.label.copyWith(
                            color: p.gold,
                            letterSpacing: 2,
                          ),
                        ),
                        Text(
                          'POWER SPIN',
                          style: SigType.headline.copyWith(
                            color: p.text,
                            fontSize: 32,
                            shadows: [
                              Shadow(color: p.energyOf(0), blurRadius: 16),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                meter,
              ],
            ),
            const Spacer(),
            if (phase == SpinPhase.used || phase == SpinPhase.revealed)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  'Next free spin in ${_hms(untilNext())}',
                  style: SigType.body.copyWith(color: p.textMuted),
                ),
              ),
            _action(p),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: () => unawaited(_showOdds(context)),
              icon: Icon(Icons.info_outline_rounded, color: p.textMuted),
              label: Text(
                'REWARDS & ODDS',
                style: SigType.label.copyWith(color: p.textMuted),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _action(SignaturePalette p) => switch (phase) {
    SpinPhase.ready || SpinPhase.drawing => SigButton(
      palette: p,
      label: 'SPIN  ·  FREE TODAY',
      colour: p.success,
      onPressed: phase == SpinPhase.ready ? onSpin : null,
    ),
    SpinPhase.spinning => SigButton.secondary(
      palette: p,
      label: 'SKIP',
      onPressed: onSkip,
    ),
    SpinPhase.revealed || SpinPhase.collecting => SigButton(
      palette: p,
      label: 'COLLECT',
      colour: p.success,
      onPressed: phase == SpinPhase.revealed ? onCollect : null,
    ),
    SpinPhase.used => SigButton(palette: p, label: 'DONE', onPressed: onClose),
  };

  Future<void> _showOdds(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheet) => SigSheetFrame(
      palette: _p,
      children: [
        Text(
          'REWARDS & ODDS',
          style: SigType.headline.copyWith(color: _p.text, fontSize: 24),
        ),
        const SizedBox(height: 12),
        SigSpinOdds(palette: _p, wheel: wheel),
        const SizedBox(height: 12),
        SigButton(
          palette: _p,
          label: 'GOT IT',
          onPressed: () => Navigator.of(sheet).pop(),
        ),
      ],
    ),
  );

  static String _hms(Duration d) {
    String two(int n) => n.toString().padLeft(2, '0');
    final s = d.isNegative ? Duration.zero : d;
    return '${two(s.inHours)}:${two(s.inMinutes % 60)}:${two(s.inSeconds % 60)}';
  }
}

class _Round extends StatelessWidget {
  const _Round({required this.icon, required this.label, this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    const p = SigSpinChrome._p;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: p.surface.withValues(alpha: 0.8),
        shape: CircleBorder(side: BorderSide(color: p.surfaceEdge, width: 1.5)),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox.square(
            dimension: 44,
            child: Icon(icon, color: p.text),
          ),
        ),
      ),
    );
  }
}
