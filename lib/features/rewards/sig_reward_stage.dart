import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/features/rewards/reward_art.dart';
import 'package:snap_circuit/game/progression/reward_delta.dart';

/// The shared reward stage (Phase 18B): the items a player received,
/// each rising out of the machine on its own beat with an energy pulse,
/// its real art and its exact quantity, then leaving towards its counter
/// when collected. Pure presentation driven by [reveal] and [collect]
/// (both 0…1), so the Power Spin, crates, the store and Journey Rewards
/// all share one choreography. [lines] come from [RewardDelta.gains].
class SigRewardStage extends StatelessWidget {
  const SigRewardStage({
    required this.palette,
    required this.lines,
    required this.reveal,
    this.collect = 0,
    this.intensity = RewardIntensity.standard,
    this.time = 0,
    this.plate = false,
    super.key,
  });

  /// Sets each count on a surface plate, for stages over busy art (the
  /// Power Spin's rotor).
  final bool plate;

  final SignaturePalette palette;
  final List<RewardLine> lines;
  final double reveal;
  final double collect;
  final RewardIntensity intensity;

  /// Seconds, for the resting shimmer.
  final double time;

  /// Reveal length for [count] items, staggered.
  static Duration revealFor(int count) =>
      SigMotion.rewardItem + SigMotion.rewardStagger * math.max(0, count - 1);

  /// Progress 0…1 of item [i] of [n] at stage progress [t].
  static double itemProgress(double t, int i, int n) {
    final total = revealFor(n).inMicroseconds;
    final start = (SigMotion.rewardStagger * i).inMicroseconds / total;
    final length = SigMotion.rewardItem.inMicroseconds / total;
    return ((t - start) / length).clamp(0.0, 1.0);
  }

  /// Art side for [count] items in [width].
  static double artFor(int count, double width) {
    final perRow = math.min(count, 3);
    final fit = (width - 16 * perRow) / perRow / 1.25;
    final base = switch (count) {
      1 => 132.0,
      2 => 112.0,
      3 => 96.0,
      _ => 84.0,
    };
    return math.min(base, fit).clamp(56.0, 132.0);
  }

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    label: 'Received ${RewardArt.summary(lines)}',
    excludeSemantics: true,
    child: LayoutBuilder(
      builder: (context, box) {
        final art = artFor(lines.length, box.maxWidth);
        return Wrap(
          alignment: WrapAlignment.center,
          runAlignment: WrapAlignment.center,
          spacing: 16,
          runSpacing: 12,
          children: [
            for (final (i, line) in lines.indexed)
              _Item(
                palette: palette,
                line: line,
                art: art,
                k: itemProgress(reveal, i, lines.length),
                collect: collect,
                rays: intensity.rays,
                gold: intensity == RewardIntensity.milestone,
                time: time + i * 0.7,
                plate: plate,
              ),
          ],
        );
      },
    ),
  );
}

class _Item extends StatelessWidget {
  const _Item({
    required this.palette,
    required this.line,
    required this.art,
    required this.k,
    required this.collect,
    required this.rays,
    required this.gold,
    required this.time,
    required this.plate,
  });

  final SignaturePalette palette;
  final RewardLine line;
  final double art;
  final double k;
  final double collect;
  final bool rays;
  final bool gold;
  final double time;
  final bool plate;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final glow = gold || line is CoinsLine ? p.gold : p.energyOf(0);
    // Rise with a soft overshoot, then rest with a slow breath.
    final rise = SigMotion.popCurve.transform(k);
    final breath = k >= 1 ? 0.02 * math.sin(time * 2.2) : 0.0;
    final leave = Curves.easeInCubic.transform(collect);
    final count = line is CoinsLine
        ? '+${(line.amount * Curves.easeOutCubic.transform(k)).round()}'
        : RewardArt.quantity(line);
    return Opacity(
      opacity: (k * 2).clamp(0.0, 1.0) * (1 - leave),
      child: Transform.translate(
        offset: Offset(0, (1 - rise) * art * 0.45 - leave * art * 0.9),
        child: Transform.scale(
          scale: (0.55 + 0.45 * rise + breath) * (1 - 0.5 * leave),
          child: SizedBox(
            width: art * 1.25,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox.square(
                  dimension: art * 1.15,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      if (rays)
                        Positioned.fill(
                          child: CustomPaint(painter: _Pulse(glow, k, time)),
                        ),
                      Image(
                        image: RewardArt.image(line),
                        width: art,
                        height: art,
                        filterQuality: FilterQuality.medium,
                        gaplessPlayback: true,
                      ),
                    ],
                  ),
                ),
                _caption(p, count),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

extension on _Item {
  Widget _caption(SignaturePalette p, String count) {
    final column = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            count,
            maxLines: 1,
            style: SigType.headline.copyWith(
              color: p.text,
              fontSize: math.max(24, art * 0.3),
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            RewardArt.label(line),
            maxLines: 1,
            style: SigType.label.copyWith(
              color: p.textMuted,
              letterSpacing: 1.2,
            ),
          ),
        ),
      ],
    );
    if (!plate) return column;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.surface.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(SigRadii.chip),
        border: Border.all(color: p.gold, width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
        child: column,
      ),
    );
  }
}

/// The energy pedestal behind an item: a soft disc, and one ring that
/// expands as the item arrives.
class _Pulse extends CustomPainter {
  _Pulse(this.colour, this.k, this.time);

  final Color colour;
  final double k;
  final double time;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    final settle = k.clamp(0.0, 1.0);
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(
          colors: [
            colour.withValues(alpha: 0.42 * settle),
            colour.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
    final ring = ((k - 0.35) / 0.65).clamp(0.0, 1.0);
    if (ring > 0 && ring < 1) {
      canvas.drawCircle(
        c,
        r * (0.45 + 0.6 * Curves.easeOutCubic.transform(ring)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.05 * (1 - ring)
          ..color = colour.withValues(alpha: 0.9 * (1 - ring)),
      );
    }
  }

  @override
  bool shouldRepaint(_Pulse old) =>
      old.k != k || old.time != time || old.colour != colour;
}
