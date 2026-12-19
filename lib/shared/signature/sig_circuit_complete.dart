import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/app/theme/cosmetic_looks.dart';
import 'package:snap_circuit/game/levels/level_prestige.dart';
import 'package:snap_circuit/shared/signature/sig_icons.dart';
import 'package:snap_circuit/shared/signature/sig_ink.dart';
import 'package:snap_circuit/shared/signature/sig_victory_burst.dart';
import 'package:snap_circuit/shared/signature/sig_victory_style.dart';

/// The CIRCUIT COMPLETE moment of the victory sequence (Phase 17, D-072):
/// an energy burst from the board's centre, then an original plate with
/// the title, and for genuinely harder levels a prestige ribbon with its
/// own colour and extra arcs. It plays over the board while the results
/// panel rises, and fades before the stars land. [t] is the victory
/// sequence progress (0…1); tapping the sequence skips it.
class SigCircuitComplete extends StatelessWidget {
  const SigCircuitComplete({
    required this.palette,
    required this.t,
    required this.prestige,
    this.event,
    this.style = VictoryStyle.classic,
    this.colours = const [],
    this.clearTop = 0,
    this.clearBottom = 0,
    super.key,
  });

  /// Space kept free at the top (HUD) and bottom (the rising results
  /// panel with its stars): the plate is centred between them, so it
  /// never sits on the panel (Phase 18C Part 2).
  final double clearTop;
  final double clearBottom;

  final SignaturePalette palette;
  final double t;
  final LevelPrestige prestige;

  /// Real progress of a running power event, shown once the title fades
  /// (e.g. "POWER REACTOR · 18 / 20"); null when none is running.
  final String? event;

  /// Equipped victory effect (Phase 17.9) and its particle colours.
  final VictoryStyle style;
  final List<Color> colours;

  static const double burstEnd = 0.3;
  static const double titleIn = 0.04;
  static const double titleOut = 0.36;
  static const double titleGone = 0.44;
  static const double eventGone = 0.86;

  double get _title {
    if (t < titleIn) return t / titleIn;
    if (t < titleOut) return 1;
    return (1 - (t - titleOut) / (titleGone - titleOut)).clamp(0, 1);
  }

  Widget _above(Widget child) => Positioned.fill(
    top: clearTop,
    bottom: clearBottom,
    child: Center(child: child),
  );

  /// The prestige's victory colour (Phase 18.11), shared with the panel.
  Color _accent(SignaturePalette p) => prestige.tone.bright;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final title = _title;
    final ribbon = prestige.ribbon;
    // A short beat after the title, gone before the results settle, so it
    // never sits over the finished board.
    final eventIn = math.min(
      ((t - titleGone) / 0.08).clamp(0.0, 1.0),
      ((eventGone - t) / 0.08).clamp(0.0, 1.0),
    );
    return IgnorePointer(
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (t < burstEnd)
            Positioned.fill(
              child: CustomPaint(
                painter: SigVictoryBurst(
                  k: t / burstEnd,
                  accent: _accent(p),
                  prestige: prestige,
                  style: style,
                  colours: style == VictoryStyle.classic ? [p.gold] : colours,
                ),
              ),
            ),
          if (title > 0)
            _above(
              Opacity(
                opacity: title,
                child: Transform.scale(
                  scale: 0.85 + 0.15 * Curves.easeOutBack.transform(title),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: _Plate(
                      palette: p,
                      accent: _accent(p),
                      ribbon: ribbon,
                      crest: prestige == LevelPrestige.superHard,
                    ),
                  ),
                ),
              ),
            ),
          if (event case final text? when eventIn > 0)
            _above(
              Opacity(
                opacity: eventIn,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: p.surface.withValues(alpha: 0.94),
                    borderRadius: BorderRadius.circular(SigRadii.chip),
                    border: Border.all(color: p.surfaceEdge),
                  ),
                  child: Text(
                    text,
                    style: SigType.label.copyWith(color: p.text),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Plate extends StatelessWidget {
  const _Plate({
    required this.palette,
    required this.accent,
    this.ribbon,
    this.crest = false,
  });

  /// Super Hard wins carry the violet lightning crest (Part 2 §7).
  final bool crest;

  final SignaturePalette palette;
  final Color accent;
  final String? ribbon;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Semantics(
      liveRegion: true,
      label:
          'Circuit complete${ribbon == null ? '' : ', ${ribbon!.toLowerCase()}'}',
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 10),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(SigRadii.button),
              border: Border.all(color: accent, width: 2.5),
              boxShadow: [
                BoxShadow(
                  color: accent.withValues(alpha: 0.45),
                  blurRadius: 18,
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (crest)
                  Image(
                    image: ArtAssets.superHardCrest,
                    width: 44,
                    height: 44,
                    filterQuality: FilterQuality.medium,
                  )
                else
                  SigArt(
                    size: 28,
                    draw: (c) =>
                        c.drawPath(SigIcons.bolt(0.9), Paint()..color = accent),
                  ),
                const SizedBox(width: 8),
                Text(
                  'CIRCUIT COMPLETE',
                  style: SigType.headline.copyWith(color: p.text, fontSize: 26),
                ),
              ],
            ),
          ),
          if (ribbon case final text?)
            Transform.translate(
              offset: const Offset(0, -4),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: accent,
                  borderRadius: BorderRadius.circular(SigRadii.chip),
                ),
                child: Text(
                  text,
                  style: SigType.label.copyWith(color: p.onAccent),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
