import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/core/constants/app_constants.dart';

/// The ElevateUrBox studio introduction that opens every cold start
/// (owner update, D-060). There is no official studio logo, so it is a
/// typographic treatment of the exact attribution with one line of
/// current drawn beneath it. It sits on Midnight Navy in both themes, the
/// colour of the native launch window, so the hand-over has no flash.
class SigStudioIntro extends StatelessWidget {
  const SigStudioIntro({required this.progress, this.still = false, super.key});

  /// 0 → 1 over [SigMotion.studio].
  final double progress;

  /// Reduced motion: everything shown at once, nothing moves.
  final bool still;

  /// The intro always uses the dark foundation (Midnight Navy).
  static const SignaturePalette palette = SignaturePalette.darkMode;

  @override
  Widget build(BuildContext context) {
    const p = palette;
    final k = still ? 1.0 : progress.clamp(0.0, 1.0);
    final appear = Curves.easeOut.transform((k / 0.35).clamp(0.0, 1.0));
    final line = Curves.easeInOutCubic.transform(
      ((k - 0.15) / 0.6).clamp(0.0, 1.0),
    );
    return ColoredBox(
      color: p.backgroundTop,
      child: Center(
        child: Opacity(
          opacity: appear,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                AppConstants.attribution,
                textAlign: TextAlign.center,
                style: SigType.body.copyWith(
                  color: p.textOnTray,
                  fontSize: 20,
                  letterSpacing: 0.6,
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: 220,
                height: 3,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: line,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(SigRadii.chip),
                        gradient: LinearGradient(
                          colors: [p.accent, p.energyOf(0)],
                        ),
                        boxShadow: [
                          BoxShadow(color: p.energyOf(0), blurRadius: 8),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
