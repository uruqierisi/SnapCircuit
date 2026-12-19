import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/app/theme/cosmetic_looks.dart';
import 'package:snap_circuit/game/board/sig_device_art.dart';
import 'package:snap_circuit/game/progression/player_profile.dart';
import 'package:snap_circuit/shared/signature/sig_frame_ring.dart';
import 'package:snap_circuit/shared/signature/sig_pressable.dart';
import 'package:snap_circuit/shared/signature/sig_widgets.dart';

/// The player card at the top of the Profile (Phase 17.7): the badge in
/// its equipped frame, the rank with its progress, and the headline
/// numbers, on the board-tray material so it reads as an object.
class SigProfileHero extends StatelessWidget {
  const SigProfileHero({
    required this.palette,
    required this.badge,
    required this.rank,
    required this.stars,
    required this.next,
    required this.chips,
    this.frame,
    this.onFrame,
    super.key,
  });

  final SignaturePalette palette;
  final DeviceModel? badge;
  final PlayerRank rank;
  final int stars;
  final PlayerRank? next;

  /// Headline numbers: (label, value).
  final List<(String, String)> chips;

  /// The equipped profile frame; null shows the plain rim.
  final FrameLook? frame;

  /// Opens the frame looks.
  final VoidCallback? onFrame;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final n = next;
    final share = n == null
        ? 1.0
        : ((stars - rank.stars) / (n.stars - rank.stars)).clamp(0.0, 1.0);
    final still = MediaQuery.disableAnimationsOf(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [p.tray, Color.lerp(p.tray, p.trayRim, 0.55)!],
        ),
        borderRadius: BorderRadius.circular(SigRadii.panel),
        border: Border.all(color: p.trayRim, width: 2),
        boxShadow: [
          BoxShadow(
            color: p.shadow,
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Semantics(
                button: onFrame != null,
                label: frame == null ? 'Profile frame' : 'Change profile frame',
                excludeSemantics: true,
                child: SigPressable(
                  onTap: onFrame,
                  child: SizedBox.square(
                    dimension: 108,
                    child: SigClock(
                      builder: (context, t) => CustomPaint(
                        painter: _BadgePainter(
                          palette: p,
                          badge: badge ?? DeviceModel.source,
                          frame: frame,
                          t: still ? 0 : t,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Semantics(
                  container: true,
                  label: n == null
                      ? 'Rank ${rank.title}, highest rank'
                      : 'Rank ${rank.title}, ${starsText(n.stars - stars)} to '
                            '${n.title}',
                  excludeSemantics: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'RANK',
                        style: SigType.label.copyWith(color: p.textOnTray),
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          rank.title.toUpperCase(),
                          style: SigType.counter.copyWith(color: p.textOnTray),
                        ),
                      ),
                      const SizedBox(height: 8),
                      _Bar(palette: p, share: share),
                      const SizedBox(height: 6),
                      Text(
                        n == null
                            ? 'HIGHEST RANK'
                            : '${starsText(n.stars - stars)} TO ${n.title}'
                                  .toUpperCase(),
                        style: SigType.label.copyWith(color: p.textOnTray),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              for (final (i, (label, value)) in chips.indexed) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: Semantics(
                    container: true,
                    label: '$label $value',
                    excludeSemantics: true,
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: p.slot.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(SigRadii.chip),
                      ),
                      child: Column(
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              value,
                              style: SigType.counter.copyWith(
                                color: p.textOnTray,
                                fontSize: 20,
                              ),
                            ),
                          ),
                          Text(
                            label,
                            style: SigType.label.copyWith(
                              color: p.textOnTray,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

String starsText(int n) => n == 1 ? '1 star' : '$n stars';

class _Bar extends StatelessWidget {
  const _Bar({required this.palette, required this.share});

  final SignaturePalette palette;
  final double share;

  @override
  Widget build(BuildContext context) => Container(
    height: 12,
    decoration: BoxDecoration(
      color: palette.slot,
      borderRadius: BorderRadius.circular(SigRadii.chip),
    ),
    padding: const EdgeInsets.all(2),
    alignment: Alignment.centerLeft,
    // heightFactor 1: the Container's alignment loosens the constraints,
    // and without it the fill had no height, so the bar looked empty
    // (Phase 18B: "22 STARS TO GRID ARCHITECT" over an empty bar).
    child: FractionallySizedBox(
      key: const ValueKey('sig-rank-fill'),
      widthFactor: share.clamp(0.04, 1.0),
      heightFactor: 1,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [palette.energyOf(0), palette.core]),
          borderRadius: BorderRadius.circular(SigRadii.chip),
          boxShadow: [
            BoxShadow(
              color: palette.energyOf(0).withValues(alpha: 0.6),
              blurRadius: 6,
            ),
          ],
        ),
      ),
    ),
  );
}

class _BadgePainter extends CustomPainter {
  _BadgePainter({
    required this.palette,
    required this.badge,
    required this.frame,
    required this.t,
  });

  final SignaturePalette palette;
  final DeviceModel badge;
  final FrameLook? frame;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final p = palette;
    final c = size.center(Offset.zero);
    final r = size.shortestSide * 0.42;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(colors: [p.trayRim, p.slot])
            .createShader(Rect.fromCircle(center: c, radius: r)),
    );
    SigDeviceArt.draw(
      canvas,
      c,
      r * 0.62,
      SigDeviceState(device: badge, channel: 0, lit: 1, time: t, badge: false),
      p,
    );
    final look = frame;
    if (look == null) {
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.08
          ..color = p.trayRim,
      );
    } else {
      paintFrameRing(canvas, c, r, look, spin: t * 0.25);
    }
  }

  @override
  bool shouldRepaint(_BadgePainter old) =>
      old.t != t || old.frame != frame || old.badge != badge;
}
