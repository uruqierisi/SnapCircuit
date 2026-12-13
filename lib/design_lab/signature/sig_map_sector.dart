import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/design_lab/signature/sig_device_art.dart';
import 'package:snap_circuit/design_lab/signature/sig_icons.dart';
import 'package:snap_circuit/design_lab/signature/sig_ink.dart';
import 'package:snap_circuit/design_lab/signature/sig_progress_preview.dart';
import 'package:snap_circuit/design_lab/signature/sig_widgets.dart';

/// One sector of the power-network map: nine level nodes rising on a
/// trace from the sector plate (bottom) to a device milestone (top). The
/// trace is energised up to the current level; locked levels are steel.
class SigMapSector extends StatelessWidget {
  const SigMapSector({
    required this.palette,
    required this.sector,
    required this.current,
    this.time = 0,
    super.key,
  });

  final SignaturePalette palette;
  final int sector;
  final int current;
  final double time;

  static const double height = 820;
  static const double _milestoneY = 74;
  static const double _firstY = height - 112;
  static const double _node = 58;

  /// Scroll offset (reverse list) that shows [level] about a third of the
  /// way up the viewport.
  static double offsetOf(int level) {
    final s = SigProgressPreview.sectorOf(level);
    final i = (level - 1) % SigProgressPreview.sectorSize;
    final fromBottom = height - _y(i);
    return math.max(0, s * height + fromBottom - 260);
  }

  /// Vertical centre of the i-th node (0 = first level, 9 = milestone).
  static double _y(int i) {
    if (i >= SigProgressPreview.sectorSize - 1) return _milestoneY;
    const step = (_firstY - _milestoneY - 96) / 8;
    return _firstY - i * step;
  }

  static double _x(int i, double width) =>
      width * (0.5 + 0.28 * math.sin(i * 0.95));

  int get _first => sector * SigProgressPreview.sectorSize + 1;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth;
        final pts = [
          for (var i = 0; i < SigProgressPreview.sectorSize; i++)
            Offset(i == 9 ? w / 2 : _x(i, w), _y(i)),
        ];
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _Trace(p, pts, _first, current, time),
              ),
            ),
            Positioned(
              left: 16,
              right: 16,
              bottom: 10,
              child: _Plate(palette: p, sector: sector),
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
                  current: current,
                  time: time,
                ),
              ),
            Positioned(
              left: 0,
              right: 0,
              top: _milestoneY - 54,
              child: _Milestone(
                palette: p,
                sector: sector,
                level: _first + 9,
                current: current,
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

  @override
  bool shouldRepaint(_Trace old) =>
      old.time != time || old.current != current || old.p != p;
}

/// The sector's name plate at its start: name left, stars right, clear of
/// the trace that runs up the middle.
class _Plate extends StatelessWidget {
  const _Plate({required this.palette, required this.sector});

  final SignaturePalette palette;
  final int sector;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final (got, most) = SigProgressPreview.sectorStars(sector);
    return Row(
      children: [
        Expanded(
          child: Text(
            'SECTOR ${sector + 1}\n'
            '${SigProgressPreview.sectorNames[sector].toUpperCase()}',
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
    required this.current,
    required this.time,
  });

  final SignaturePalette palette;
  final int level;
  final int current;
  final double time;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final done = level < current;
    final here = level == current;
    final stars = SigProgressPreview.starsOf(level);
    final state = done ? 'completed, $stars stars' : (here ? 'play' : 'locked');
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
      button: here,
      excludeSemantics: true,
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
                  ink2.line(p.accent.withValues(alpha: 0.4 + 0.6 * ring), 0.1),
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
                      draw: (c) => SigIcons.star(c, p, fill: s < stars ? 1 : 0),
                    ),
                ],
              ),
            ),
          if (here)
            Positioned(
              bottom: -16,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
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
    );
  }
}

/// The milestone closing a sector: the device it unlocks on a dark
/// substation pad, powered once the sector is complete.
class _Milestone extends StatelessWidget {
  const _Milestone({
    required this.palette,
    required this.sector,
    required this.level,
    required this.current,
    required this.time,
  });

  final SignaturePalette palette;
  final int sector;
  final int level;
  final int current;
  final double time;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final device = SigProgressPreview.milestoneDevice(sector);
    final open = level < current;
    final here = level == current;
    return Semantics(
      container: true,
      label:
          'Level $level milestone, ${device.label}, '
          '${open ? 'unlocked' : (here ? 'play' : 'locked')}',
      excludeSemantics: true,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Expanded(child: SizedBox()),
          Container(
            width: 108,
            height: 108,
            decoration: BoxDecoration(
              color: p.tray,
              borderRadius: BorderRadius.circular(SigRadii.panel),
              border: Border.all(
                color: open || here ? p.energyOf(0) : p.trayRim,
                width: 3,
              ),
            ),
            child: Opacity(
              opacity: open || here ? 1 : 0.55,
              child: SigDeviceView(
                palette: p,
                size: 64,
                state: SigDeviceState(
                  device: device,
                  channel: 0,
                  lit: open ? 1 : 0,
                  time: time,
                  badge: false,
                ),
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(left: 12),
              child: Text(
                'LV $level\n${device.label.toUpperCase()}',
                style: SigType.label.copyWith(
                  color: open ? p.text : p.textMuted,
                  height: 1.3,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
