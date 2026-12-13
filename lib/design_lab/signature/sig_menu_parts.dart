import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/design_lab/signature/sig_device_art.dart';
import 'package:snap_circuit/design_lab/signature/sig_icons.dart';
import 'package:snap_circuit/design_lab/signature/sig_ink.dart';
import 'package:snap_circuit/design_lab/signature/sig_progress_preview.dart';
import 'package:snap_circuit/design_lab/signature/sig_widgets.dart';

/// Campaign progress on the menu: current sector, its ten-level charge
/// bar and the stars earned (preview data, never the save).
class SigMenuProgress extends StatelessWidget {
  const SigMenuProgress({required this.palette, super.key});

  final SignaturePalette palette;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    const current = SigProgressPreview.current;
    final sector = SigProgressPreview.sectorOf(current);
    const done = (current - 1) % SigProgressPreview.sectorSize;
    return Semantics(
      label:
          'Sector ${sector + 1}, $done of ${SigProgressPreview.sectorSize} '
          'levels, ${SigProgressPreview.totalStars} stars',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'SECTOR ${sector + 1} · '
                  '${SigProgressPreview.sectorNames[sector].toUpperCase()}',
                  style: SigType.label.copyWith(color: p.textMuted),
                ),
              ),
              SigArt(size: 18, draw: (c) => SigIcons.star(c, p)),
              const SizedBox(width: 4),
              Text(
                '${SigProgressPreview.totalStars}',
                style: SigType.label.copyWith(color: p.text),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              for (var i = 0; i < SigProgressPreview.sectorSize; i++) ...[
                Expanded(
                  child: Container(
                    height: 8,
                    decoration: BoxDecoration(
                      color: i < done
                          ? p.energyBodyOf(0)
                          : i == done
                          ? p.accent.withValues(alpha: 0.35)
                          : p.surfaceEdge,
                      borderRadius: BorderRadius.circular(SigRadii.chip / 2),
                    ),
                  ),
                ),
                if (i < SigProgressPreview.sectorSize - 1)
                  const SizedBox(width: 3),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// A secondary destination: a calm surface tile with its own icon, so
/// the single green Play stays the only loud action.
class SigDestination extends StatelessWidget {
  const SigDestination({
    required this.palette,
    required this.label,
    required this.icon,
    super.key,
  });

  final SignaturePalette palette;
  final String label;
  final Widget icon;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Container(
        height: 74,
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(SigRadii.tool),
          boxShadow: [
            BoxShadow(
              color: p.shadow,
              offset: const Offset(0, 3),
              blurRadius: 6,
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox.square(dimension: 40, child: Center(child: icon)),
            const SizedBox(height: 4),
            Text(label, style: SigType.label.copyWith(color: p.text)),
          ],
        ),
      ),
    );
  }

  /// Map: three level nodes on an energised trace.
  static Widget mapIcon(SignaturePalette p) => SigArt(
    size: 36,
    draw: (c) {
      const pts = [Offset(-0.7, 0.6), Offset(0, -0.1), Offset(0.7, -0.6)];
      c
        ..drawLine(pts[0], pts[1], SigInk(c, p).line(p.energyOf(0), 0.2))
        ..drawLine(pts[1], pts[2], SigInk(c, p).line(p.lockedInlay, 0.2));
      for (final (i, o) in pts.indexed) {
        SigInk(c, p).solid(
          SigInk.rr(o.dx - 0.26, o.dy - 0.26, 0.52, 0.52, 0.12),
          i < 2 ? p.energyBodyOf(0) : p.lockedBody,
          outline: 0.06,
        );
      }
    },
  );

  /// Devices: the lamp, lit.
  static Widget devicesIcon(SignaturePalette p) => SigDeviceView(
    palette: p,
    size: 34,
    state: const SigDeviceState(
      device: LabDevice.lamp,
      channel: 1,
      lit: 1,
      badge: false,
    ),
  );

  /// Daily: a calendar sheet with a star.
  static Widget dailyIcon(SignaturePalette p) => SigArt(
    size: 34,
    draw: (c) {
      final ink = SigInk(c, p)
        ..solid(SigInk.rr(-0.8, -0.7, 1.6, 1.5, 0.2), p.shell, outline: 0.07);
      c.drawRRect(
        RRect.fromLTRBR(-0.8, -0.7, 0.8, -0.3, const Radius.circular(0.2)),
        Paint()..color = p.danger,
      );
      for (final x in const [-0.4, 0.4]) {
        c.drawLine(Offset(x, -0.9), Offset(x, -0.5), ink.line(p.casing, 0.14));
      }
      c
        ..save()
        ..translate(0, 0.25)
        ..scale(0.45);
      SigIcons.star(c, p);
      c.restore();
    },
  );
}
