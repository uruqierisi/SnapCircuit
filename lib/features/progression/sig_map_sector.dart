import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/features/progression/sig_map_landmarks.dart';
import 'package:snap_circuit/features/progression/sig_map_milestone.dart';
import 'package:snap_circuit/game/progression/campaign_sectors.dart';
import 'package:snap_circuit/game/progression/progress_view.dart';
import 'package:snap_circuit/shared/signature/sig_icons.dart';
import 'package:snap_circuit/shared/signature/sig_ink.dart';
import 'package:snap_circuit/shared/signature/sig_pressable.dart';

/// One sector of the power-network map: nine level nodes rising on a
/// trace from the sector plate (bottom) to a device milestone (top). The
/// trace is energised up to the current level; locked levels are steel.
/// Unlocked levels open through [onLevel]; locked ones cannot be opened.
class SigMapSector extends StatelessWidget {
  const SigMapSector({
    required this.palette,
    required this.sector,
    required this.progress,
    this.onLevel,
    this.onLocked,
    this.time = 0,
    super.key,
  });

  final SignaturePalette palette;
  final int sector;
  final ProgressView progress;
  final ValueChanged<int>? onLevel;

  /// A tap on a locked level (the map explains how to unlock it).
  final ValueChanged<int>? onLocked;
  final double time;

  int get current => progress.current;

  static const double height = 820;
  static const double _milestoneY = 74;
  static const double _firstY = height - 112;
  static const double _node = 58;

  /// Scroll offset (reverse list) that shows [level] about a third of the
  /// way up the viewport.
  static double offsetOf(int level) {
    final s = CampaignSectors.sectorOf(level);
    final i = (level - 1) % CampaignSectors.size;
    final fromBottom = height - _y(i);
    return math.max(0, s * height + fromBottom - 260);
  }

  /// Vertical centre of the i-th node (0 = first level, 9 = milestone).
  static double _y(int i) {
    if (i >= CampaignSectors.size - 1) return _milestoneY;
    const step = (_firstY - _milestoneY - 96) / 8;
    return _firstY - i * step;
  }

  static double _x(int i, double width) =>
      width * (0.5 + 0.28 * math.sin(i * 0.95));

  int get _first => sector * CampaignSectors.size + 1;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth;
        final pts = [
          for (var i = 0; i < CampaignSectors.size; i++)
            Offset(i == 9 ? w / 2 : _x(i, w), _y(i)),
        ];
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: SigMapLandmarks(
                palette: p,
                sector: sector,
                progress: progress,
                time: time,
              ),
            ),
            Positioned.fill(
              child: CustomPaint(
                painter: _Trace(p, pts, _first, current, time),
              ),
            ),
            Positioned(
              left: 16,
              right: 16,
              bottom: 10,
              child: _Plate(palette: p, sector: sector, progress: progress),
            ),
            for (var i = 0; i < 9; i++)
              Positioned(
                left: pts[i].dx - _node / 2,
                top: pts[i].dy - _node / 2,
                width: _node,
                height: _node,
                child: _Node(
                  palette: p,
                  level: _first + i,
                  progress: progress,
                  onLevel: onLevel,
                  onLocked: onLocked,
                  time: time,
                ),
              ),
            Positioned(
              left: 0,
              right: 0,
              top: _milestoneY - 54,
              child: SigMapMilestone(
                palette: p,
                sector: sector,
                level: _first + 9,
                progress: progress,
                onLevel: onLevel,
                onLocked: onLocked,
                time: time,
              ),
            ),
          ],
        );
      },
    );
  }
}

/// The trace through the sector, entering from the sector below and
/// leaving to the one above. Lit segments carry a travelling pulse.
class _Trace extends CustomPainter {
  _Trace(this.p, this.pts, this.first, this.current, this.time);

  final SignaturePalette p;
  final List<Offset> pts;
  final int first;
  final int current;
  final double time;

  @override
  void paint(Canvas canvas, Size size) {
    final route = [
      Offset(size.width / 2, size.height),
      ...pts,
      Offset(size.width / 2, 0),
    ];
    _halo(canvas);
    Paint stroke(double w, Color c) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round
      ..color = c;
    for (var j = 0; j < route.length - 1; j++) {
      final a = route[j];
      final b = route[j + 1];
      // The segment feeds the level at route[j + 1].
      final lit = first + j <= current;
      if (lit) {
        // Energy haze along the powered route.
        canvas.drawLine(
          a,
          b,
          stroke(24, p.energyOf(0).withValues(alpha: 0.16)),
        );
      }
      canvas
        ..drawLine(a, b, stroke(14, p.tray))
        ..drawLine(a, b, stroke(5, lit ? p.energyOf(0) : p.lockedInlay));
      if (!lit) continue;
      canvas.drawLine(a, b, stroke(2, p.core));
      final k = (time * 0.9 + j * 0.37) % 1;
      final at = Offset.lerp(a, b, k) ?? a;
      canvas
        ..drawCircle(
          at,
          7,
          Paint()..color = p.energyOf(0).withValues(alpha: 0.35),
        )
        ..drawCircle(at, 3.2, Paint()..color = p.core);
    }
  }

  /// A breathing halo behind the current level, so it is found at a
  /// glance.
  void _halo(Canvas canvas) {
    final i = current - first;
    if (i < 0 || i >= pts.length - 1) return;
    final at = pts[i];
    final k = 0.5 + 0.5 * math.sin(time * 3);
    final r = 52 + 8 * k;
    canvas.drawCircle(
      at,
      r,
      Paint()
        ..shader = RadialGradient(
          colors: [
            p.accent.withValues(alpha: 0.45 + 0.2 * k),
            p.accent.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: at, radius: r)),
    );
  }

  @override
  bool shouldRepaint(_Trace old) =>
      old.time != time || old.current != current || old.p != p;
}

/// The sector's name plate at its start: name left, stars right, clear of
/// the trace that runs up the middle.
class _Plate extends StatelessWidget {
  const _Plate({
    required this.palette,
    required this.sector,
    required this.progress,
  });

  final SignaturePalette palette;
  final int sector;
  final ProgressView progress;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final (got, most) = progress.sectorStars(sector);
    return Row(
      children: [
        Expanded(
          child: Text(
            '${CampaignSectors.titleOf(sector)}\n'
            '${CampaignSectors.nameOf(sector).toUpperCase()}',
            style: SigType.label.copyWith(color: p.textMuted, height: 1.3),
          ),
        ),
        const SizedBox(width: 60),
        Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              SigArt(
                size: 18,
                draw: (c) => SigIcons.star(c, p, fill: got > 0 ? 1 : 0),
              ),
              const SizedBox(width: 4),
              Text(
                '$got / $most',
                style: SigType.label.copyWith(color: p.textMuted),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Node extends StatelessWidget {
  const _Node({
    required this.palette,
    required this.level,
    required this.progress,
    required this.onLevel,
    required this.onLocked,
    required this.time,
  });

  final SignaturePalette palette;
  final int level;
  final ProgressView progress;
  final ValueChanged<int>? onLevel;
  final ValueChanged<int>? onLocked;
  final double time;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final done = progress.isCompleted(level);
    final here = !done && level == progress.current;
    final open = progress.isUnlocked(level);
    final stars = progress.starsOf(level);
    final state = done ? 'completed, $stars stars' : (here ? 'play' : 'locked');
    final call = open ? onLevel : onLocked;
    final tap = call == null ? null : () => call(level);
    final face = done
        ? p.energyBodyOf(0)
        : here
        ? p.tileFace
        : p.lockedBody;
    final ink = done ? p.core : (here ? p.text : p.lockedInlay);
    final ring = here ? 0.5 + 0.5 * math.sin(time * 4) : 0.0;
    return Semantics(
      container: true,
      label: 'Level $level, $state',
      button: tap != null,
      onTap: tap,
      excludeSemantics: true,
      child: SigPressable(
        onTap: tap,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            SigArt(
              size: 58,
              draw: (c) {
                final ink2 = SigInk(c, p);
                if (here) {
                  c.drawRRect(
                    RRect.fromLTRBR(-1, -1, 1, 1, const Radius.circular(0.34)),
                    ink2.line(
                      p.accent.withValues(alpha: 0.4 + 0.6 * ring),
                      0.1,
                    ),
                  );
                }
                ink2.solid(
                  SigInk.rr(-0.8, -0.8, 1.6, 1.6, 0.22),
                  face,
                  outline: 0.06,
                );
              },
            ),
            if (!done && !here)
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SigArt(size: 14, draw: (c) => SigIcons.lock(c, p, ink)),
                  Text(
                    '$level',
                    style: SigType.counter.copyWith(color: ink, fontSize: 16),
                  ),
                ],
              )
            else
              Text(
                '$level',
                style: SigType.counter.copyWith(color: ink, fontSize: 22),
              ),
            if (done)
              Positioned(
                bottom: -8,
                child: Row(
                  children: [
                    for (var s = 0; s < 3; s++)
                      SigArt(
                        size: 15,
                        draw: (c) =>
                            SigIcons.star(c, p, fill: s < stars ? 1 : 0),
                      ),
                  ],
                ),
              ),
            if (here)
              Positioned(
                bottom: -16,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: p.accent,
                    borderRadius: BorderRadius.circular(SigRadii.chip),
                  ),
                  child: Text(
                    'PLAY',
                    style: SigType.label.copyWith(color: p.onAccent),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
