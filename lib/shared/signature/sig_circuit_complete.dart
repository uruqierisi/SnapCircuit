import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/game/levels/level_prestige.dart';
import 'package:snap_circuit/shared/signature/sig_icons.dart';
import 'package:snap_circuit/shared/signature/sig_ink.dart';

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
    super.key,
  });

  final SignaturePalette palette;
  final double t;
  final LevelPrestige prestige;

  /// Real progress of a running power event, shown once the title fades
  /// (e.g. "POWER REACTOR · 18 / 20"); null when none is running.
  final String? event;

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

  Color _accent(SignaturePalette p) => switch (prestige) {
    LevelPrestige.normal => p.energyOf(0),
    LevelPrestige.hard => p.warning,
    LevelPrestige.superHard => p.danger,
  };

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
                painter: _Burst(p, t / burstEnd, _accent(p), prestige),
              ),
            ),
          if (title > 0)
            Opacity(
              opacity: title,
              child: Transform.scale(
                scale: 0.85 + 0.15 * Curves.easeOutBack.transform(title),
                child: _Plate(palette: p, accent: _accent(p), ribbon: ribbon),
              ),
            ),
          if (event case final text? when eventIn > 0)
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
                child: Text(text, style: SigType.label.copyWith(color: p.text)),
              ),
            ),
        ],
      ),
    );
  }
}

class _Plate extends StatelessWidget {
  const _Plate({required this.palette, required this.accent, this.ribbon});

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

/// Expanding energy rings and radial sparks; harder levels add arcs.
class _Burst extends CustomPainter {
  _Burst(this.p, this.k, this.accent, this.prestige);

  final SignaturePalette p;
  final double k;
  final Color accent;
  final LevelPrestige prestige;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = Offset(size.width / 2, size.height * 0.42);
    final reach = size.shortestSide * 0.62;
    final e = Curves.easeOutCubic.transform(k);
    final fade = 1 - k;
    for (var ring = 0; ring < 3; ring++) {
      final r = reach * (e - ring * 0.12).clamp(0.0, 1.0);
      if (r <= 0) continue;
      canvas.drawCircle(
        centre,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6 - ring * 1.5
          ..color = accent.withValues(alpha: 0.8 * fade),
      );
    }
    final sparks = 12 + prestige.index * 6;
    for (var i = 0; i < sparks; i++) {
      final a = i * 2 * math.pi / sparks;
      final d = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(
        centre + d * reach * e * 0.55,
        centre + d * reach * e * 0.8,
        Paint()
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round
          ..color = p.gold.withValues(alpha: fade),
      );
    }
    if (prestige == LevelPrestige.normal) return;
    for (var i = 0; i < prestige.index * 3; i++) {
      final a = i * 2 * math.pi / (prestige.index * 3) + k * 2;
      final path = Path()..moveTo(centre.dx, centre.dy);
      Offset at;
      for (var s = 1; s <= 5; s++) {
        final jitter = (s.isEven ? 1 : -1) * 0.18;
        final d = Offset(math.cos(a + jitter), math.sin(a + jitter));
        at = centre + d * (reach * e * s / 5);
        path.lineTo(at.dx, at.dy);
      }
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..color = accent.withValues(alpha: 0.9 * fade),
      );
    }
  }

  @override
  bool shouldRepaint(_Burst old) => old.k != k || old.accent != accent;
}
