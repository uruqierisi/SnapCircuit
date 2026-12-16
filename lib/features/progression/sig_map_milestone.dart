import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/app/theme/art_tones.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/game/board/sig_device_art.dart';
import 'package:snap_circuit/game/levels/campaign_structure.dart';
import 'package:snap_circuit/game/progression/campaign_sectors.dart';
import 'package:snap_circuit/game/progression/progress_view.dart';
import 'package:snap_circuit/shared/signature/sig_pressable.dart';
import 'package:snap_circuit/shared/signature/sig_widgets.dart';

/// The milestone closing a sector: the device it unlocks on a dark
/// substation pad, powered once the sector is complete.
class SigMapMilestone extends StatelessWidget {
  const SigMapMilestone({
    required this.palette,
    required this.sector,
    required this.level,
    required this.progress,
    required this.onLevel,
    required this.time,
    this.onLocked,
    super.key,
  });

  final SignaturePalette palette;
  final int sector;
  final int level;
  final ProgressView progress;
  final ValueChanged<int>? onLevel;
  final ValueChanged<int>? onLocked;
  final double time;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final device = CampaignSectors.milestoneDevice(sector);
    final open = progress.isCompleted(level);
    final here = !open && level == progress.current;
    final call = progress.isUnlocked(level) ? onLevel : onLocked;
    final tap = call == null ? null : () => call(level);
    final tier = MilestoneTier.of(level);
    return Semantics(
      container: true,
      button: tap != null,
      label:
          'Level $level milestone, ${device.label}, '
          '${open ? 'completed' : (here ? 'play' : 'locked')}',
      onTap: tap,
      excludeSemantics: true,
      child: SigPressable(
        onTap: tap,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Expanded(child: SizedBox()),
            SizedBox(
              width: 116,
              height: 116,
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  if (tier == MilestoneTier.world)
                    Positioned(
                      top: -34,
                      width: 150,
                      height: 150,
                      // Solid, so the trace never shows through; an
                      // unreached gate is drained of colour instead.
                      child: _gate(lit: open || here, dark: p.dark),
                    ),
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _Pad(
                        palette: p,
                        tier: tier,
                        open: open,
                        here: here,
                        time: time,
                      ),
                    ),
                  ),
                  Opacity(
                    opacity: open || here ? 1 : 0.55,
                    child: SigDeviceView(
                      palette: p,
                      size: tier == MilestoneTier.checkpoint ? 64 : 70,
                      state: SigDeviceState(
                        device: device,
                        channel: 0,
                        lit: open ? 1 : 0,
                        time: time,
                        badge: false,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(left: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      margin: const EdgeInsets.only(bottom: 3),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: p.tray,
                        borderRadius: BorderRadius.circular(SigRadii.chip),
                      ),
                      child: Text(
                        tier.tag,
                        style: SigType.label.copyWith(
                          color: tier == MilestoneTier.checkpoint
                              ? p.textOnTray
                              : p.gold,
                          fontSize: 10,
                        ),
                      ),
                    ),
                    Text(
                      'LV $level\n${device.label.toUpperCase()}',
                      style: SigType.label.copyWith(
                        color: open ? p.text : p.textMuted,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Widget _gate({required bool lit, required bool dark}) {
  Widget image = Image.asset(
    ArtAssets.worldGate,
    cacheWidth: 300,
    gaplessPlayback: true,
  );
  if (!lit) {
    image = ColorFiltered(
      colorFilter: const ColorFilter.matrix(ArtTones.unpowered),
      child: image,
    );
  }
  if (dark) {
    image = ColorFiltered(
      colorFilter: const ColorFilter.matrix(ArtTones.night),
      child: image,
    );
  }
  return image;
}

/// How grand a milestone is: every checkpoint closes on a device, every
/// 100 levels on a sector finale, every world on its gate.
enum MilestoneTier {
  checkpoint('CHECKPOINT'),
  sector('SECTOR FINALE'),
  world('WORLD GATE');

  const MilestoneTier(this.tag);

  /// The label above the level.
  final String tag;

  static MilestoneTier of(int level) {
    if (level % CampaignStructure.levelsPerWorld == 0) return world;
    if (level % CampaignStructure.levelsPerSector == 0) return sector;
    return checkpoint;
  }
}

/// The milestone's substation pad: a round plinth with an energy ring,
/// powered once reached, breathing while it is the level to play, and
/// rimmed in gold for sector and world finales.
class _Pad extends CustomPainter {
  _Pad({
    required this.palette,
    required this.tier,
    required this.open,
    required this.here,
    required this.time,
  });

  final SignaturePalette palette;
  final MilestoneTier tier;
  final bool open;
  final bool here;
  final double time;

  @override
  void paint(Canvas canvas, Size size) {
    final p = palette;
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    final energy = p.energyOf(0);
    final k = 0.5 + 0.5 * math.sin(time * 3);
    if (open || here) {
      final glow = r * (1.25 + (here ? 0.12 * k : 0));
      canvas.drawCircle(
        c,
        glow,
        Paint()
          ..shader = RadialGradient(
            colors: [
              energy.withValues(alpha: here ? 0.35 + 0.25 * k : 0.4),
              energy.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromCircle(center: c, radius: glow)),
      );
    }
    if (tier == MilestoneTier.world) return; // the gate is the frame
    canvas
      ..drawCircle(c, r * 0.9, Paint()..color = p.tray)
      ..drawCircle(
        c,
        r * 0.9,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = tier == MilestoneTier.sector ? 5 : 3
          ..color = tier == MilestoneTier.sector
              ? p.gold
              : (open || here ? energy : p.trayRim),
      );
    if (open || here) {
      // Ticks round the ring, turning slowly when powered.
      final tick = Paint()
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..color = energy.withValues(alpha: open ? 0.9 : 0.4 + 0.5 * k);
      for (var i = 0; i < 12; i++) {
        final a = i * math.pi / 6 + (open ? time * 0.4 : 0);
        final d = Offset(math.cos(a), math.sin(a));
        canvas.drawLine(c + d * r * 0.98, c + d * r * 1.08, tick);
      }
    }
  }

  @override
  bool shouldRepaint(_Pad old) =>
      old.time != time ||
      old.open != open ||
      old.here != here ||
      old.palette != palette ||
      old.tier != tier;
}
