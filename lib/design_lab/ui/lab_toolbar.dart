import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/tokens/dimensions.dart';
import 'package:snap_circuit/design_lab/art/concept_art.dart';
import 'package:snap_circuit/design_lab/art/glyphs.dart';
import 'package:snap_circuit/design_lab/concept.dart';
import 'package:snap_circuit/design_lab/ui/lab_kit.dart';

/// Proposed five-booster toolbar. Non-interactive design preview: it is
/// visibly tagged and wrapped in [IgnorePointer]; production gameplay keeps
/// its reserved, empty region until Phase 7 (D-050).
class LabToolbar extends StatelessWidget {
  const LabToolbar({required this.look, this.armed, super.key});

  static const double height = 96;

  /// Sample inventory shown in the preview (not the economy).
  static const Map<LabBooster, int> sampleCounts = {
    LabBooster.hammer: 1,
    LabBooster.hint: 3,
    LabBooster.freeTurn: 2,
    LabBooster.undo: 0,
    LabBooster.shuffle: 1,
  };

  final LabLook look;

  /// A booster drawn in its armed state.
  final LabBooster? armed;

  Color _tint(LabBooster b) {
    final p = look.palette;
    return switch (b) {
      LabBooster.hammer => p.accent,
      LabBooster.hint => p.reward,
      LabBooster.freeTurn => p.channel(2),
      LabBooster.undo => p.channel(0),
      LabBooster.shuffle => p.channel(4),
    };
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Semantics(
      label: 'Booster toolbar design preview, not interactive',
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, 0),
        child: SizedBox(
          height: height,
          child: Row(
            children: [
              for (final b in LabBooster.values) ...[
                if (b != LabBooster.hammer) const SizedBox(width: Space.sm),
                Expanded(child: _slot(b)),
              ],
            ],
          ),
        ),
      ),
    ),
  );

  Widget _slot(LabBooster b) {
    final p = look.palette;
    final count = sampleCounts[b] ?? 0;
    final isArmed = armed == b;
    final tint = _tint(b);
    final base = look.panel();
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: DecoratedBox(
            decoration: isArmed
                ? base.copyWith(
                    border: Border.all(color: tint, width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: tint.withValues(alpha: 0.45),
                        blurRadius: 16,
                      ),
                    ],
                  )
                : base,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                GlyphView(
                  look: look,
                  parts: Glyphs.booster(b),
                  size: 36,
                  tint: tint,
                ),
                const SizedBox(height: Space.xs),
                Text(
                  b.label,
                  maxLines: 1,
                  overflow: TextOverflow.fade,
                  softWrap: false,
                  style: look
                      .labelStyle(isArmed ? tint : p.text)
                      .copyWith(letterSpacing: look.chrome.labelSpacing * 0.4),
                ),
              ],
            ),
          ),
        ),
        Positioned(
          top: -Space.xs,
          right: -Space.xs,
          child: Container(
            constraints: const BoxConstraints(minWidth: 20),
            height: 20,
            padding: const EdgeInsets.symmetric(horizontal: Space.xs),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: count == 0 ? p.panel : tint,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: count == 0
                    ? p.panelEdge
                    : ConceptArt.mix(tint, p.trayEdge, 0.3),
              ),
            ),
            child: count == 0
                ? GlyphView(
                    look: look,
                    parts: Glyphs.icon(LabIcon.coin),
                    size: 12,
                    tint: p.reward,
                  )
                : Text(
                    '$count',
                    style: look
                        .labelStyle(p.onAccent)
                        .copyWith(letterSpacing: 0),
                  ),
          ),
        ),
      ],
    );
  }
}

/// A small tag that marks lab screens as previews.
class LabPreviewTag extends StatelessWidget {
  const LabPreviewTag({required this.look, required this.text, super.key});

  final LabLook look;
  final String text;

  @override
  Widget build(BuildContext context) => Center(
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: look.labelStyle(look.palette.textMuted.withValues(alpha: 0.8)),
    ),
  );
}
