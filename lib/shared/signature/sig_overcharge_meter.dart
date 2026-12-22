import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/app/theme/tokens/dimensions.dart';
import 'package:snap_circuit/game/progression/overcharge_state.dart';
import 'package:snap_circuit/shared/l10n/moment_text.dart';

/// The five-stage OVERCHARGE energy indicator (brief §11): compact, five
/// cells that light from stage [before] to [stage] as [fill] runs, and
/// the stage name. The reward a win earned is shown by the victory
/// banner, not here (Phase 18F.1 §9: one place per message).
class SigOverchargeMeter extends StatelessWidget {
  const SigOverchargeMeter({
    required this.palette,
    required this.stage,
    this.before,
    this.fill = 1,
    this.compact = false,
    this.labelled = true,
    super.key,
  });

  final SignaturePalette palette;
  final int stage;
  final int? before;
  final double fill;
  final bool compact;

  /// False when the headline above already names the stage (the victory
  /// banner says OVERCHARGED!; the meter does not repeat it).
  final bool labelled;

  /// The stage line: OVERCHARGE · ENERGIZED, or OVERCHARGED alone at the
  /// top stage (never "OVERCHARGE · OVERCHARGED").
  static String label(int stage) => switch (stage) {
    0 => MomentText.streak(),
    OverchargeState.stages => MomentText.stage(stage),
    _ => '${MomentText.streak()} · ${MomentText.stage(stage)}',
  };

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final from = before ?? stage;
    // A new cycle (6th win) restarts at one: fill from empty.
    final start = stage < from ? 0 : from;
    final shown = start + (stage - start) * fill;
    final text = label(stage);
    return Semantics(
      label: '$text, stage $stage of ${OverchargeState.stages}',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CustomPaint(
            size: Size(compact ? 64 : 92, compact ? 12 : 16),
            painter: _CellsPainter(p, shown),
          ),
          if (labelled) ...[
            const SizedBox(width: Space.sm),
            Flexible(
              child: Text(
                text,
                overflow: TextOverflow.ellipsis,
                style: SigType.label.copyWith(
                  color: stage == OverchargeState.stages ? p.text : p.textMuted,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CellsPainter extends CustomPainter {
  _CellsPainter(this.p, this.shown);

  final SignaturePalette p;

  /// Lit cells, fractional while filling.
  final double shown;

  @override
  void paint(Canvas canvas, Size size) {
    const n = OverchargeState.stages;
    final gap = size.height * 0.25;
    final w = (size.width - gap * (n - 1)) / n;
    final full = shown >= n - 0.001;
    for (var i = 0; i < n; i++) {
      final r = RRect.fromRectAndRadius(
        Rect.fromLTWH(i * (w + gap), 0, w, size.height),
        Radius.circular(size.height * 0.3),
      );
      canvas.drawRRect(r, Paint()..color = p.slot);
      final lit = (shown - i).clamp(0.0, 1.0);
      if (lit <= 0) continue;
      // Each stage burns hotter: blue, cyan-violet, up to white-violet.
      final colour =
          Color.lerp(p.materials[0], p.materials[2], i / (n - 1)) ??
          p.materials[0];
      canvas.drawRRect(
        r,
        Paint()..color = colour.withValues(alpha: 0.35 + 0.65 * lit),
      );
      if (full) {
        canvas.drawRRect(
          r.inflate(size.height * 0.15),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = math.max(1, size.height * 0.1)
            ..color = p.core.withValues(alpha: 0.6),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_CellsPainter old) => old.shown != shown || old.p != p;
}
