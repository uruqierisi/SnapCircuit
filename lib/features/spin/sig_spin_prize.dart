import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/features/rewards/reward_art.dart';
import 'package:snap_circuit/features/rewards/scene_frame.dart';
import 'package:snap_circuit/game/economy/power_spin.dart';
import 'package:snap_circuit/game/progression/reward_delta.dart';

/// The headline for what a spin actually paid ("+40 COINS"), from the
/// saved delta, never from the nominal prize.
String spinPaidText(List<RewardLine> lines) => lines
    .map((l) => '${RewardArt.quantity(l)} ${RewardArt.label(l)}')
    .join('  ·  ');

/// Why the payout differs from the prize, if it does: a lives prize with
/// lives already full pays coins (the published fallback).
String? spinPaidNote(SpinPrize prize, List<RewardLine> lines) =>
    switch (prize) {
      SpinLives() when lines.every((l) => l is CoinsLine) =>
        'Your lives are already full!',
      SpinLives() => 'Lives refilled!',
      _ => null,
    };

/// The prize drawn out of the winning face onto the chamber's plinth
/// (Phase 18C): each paid item lifts out at [from] (the face under the
/// pointer), arcs down into the spotlight and lands on the plinth, then
/// a readable plate shows the exact payout. [k] 0…1 is the extraction,
/// [plate] 0…1 the plate's arrival, [gone] 0…1 the collection.
class SigSpinPrize extends StatelessWidget {
  const SigSpinPrize({
    required this.frame,
    required this.from,
    required this.lines,
    required this.prize,
    required this.k,
    required this.plate,
    required this.time,
    this.gone = 0,
    this.plateKey,
    this.plateLimit = double.infinity,
    super.key,
  });

  /// The lowest the plate may reach (above the buttons on short screens).
  final double plateLimit;

  final SceneFrame frame;
  final Offset from;
  final List<RewardLine> lines;
  final SpinPrize prize;
  final double k;
  final double plate;
  final double time;
  final double gone;

  /// Marks the plate (where collected coins fly from).
  final GlobalKey? plateKey;

  @override
  Widget build(BuildContext context) {
    if (lines.isEmpty) return const SizedBox.shrink();
    final base = frame.point(SceneFixtures.spinPlinth);
    final width = frame.w(SceneFixtures.spinPlinthWidth);
    final n = lines.length;
    final side = math.min(width * 0.62, width * 1.1 / n);
    final small = side * 0.45;
    final children = <Widget>[];
    for (var i = 0; i < n; i++) {
      final local = ((k - i * 0.12) / (1 - (n - 1) * 0.12)).clamp(0.0, 1.0);
      final land = Offset(
        base.dx + (i - (n - 1) / 2) * side * 0.95,
        base.dy - side * 0.42,
      );
      final e = Curves.easeInOutCubic.transform(local);
      // An arc: up out of the face first, then down onto the plinth.
      final mid = Offset((from.dx + land.dx) / 2, from.dy - side * 0.35);
      final pos = _bezier(from, mid, land, e);
      final size = small + (side - small) * Curves.easeOut.transform(local);
      final settle = local >= 1
          ? 1 + 0.03 * math.sin(time * 2.4 + i)
          : 1 + 0.12 * math.sin(local * math.pi);
      final fade = 1 - gone;
      children.add(
        Positioned(
          left: pos.dx - size / 2,
          top: pos.dy - size / 2 - gone * side * 0.4,
          width: size,
          height: size,
          child: Opacity(
            opacity: (local * 4).clamp(0.0, 1.0) * fade,
            child: Transform.scale(
              scale: settle * (1 - 0.3 * gone),
              child: Image(
                image: RewardArt.image(lines[i]),
                fit: BoxFit.contain,
                filterQuality: FilterQuality.medium,
              ),
            ),
          ),
        ),
      );
    }
    final note = spinPaidNote(prize, lines);
    const p = SignaturePalette.darkMode;
    children.add(
      Positioned(
        left: base.dx - width * 0.8,
        width: width * 1.6,
        top: math.min(base.dy + width * 0.2, plateLimit - _plateHeight),
        child: Opacity(
          opacity: plate.clamp(0.0, 1.0) * (1 - gone),
          child: Transform.translate(
            offset: Offset(0, (1 - plate) * 18),
            child: Center(
              child: Container(
                key: plateKey,
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 10),
                decoration: BoxDecoration(
                  color: p.surface.withValues(alpha: 0.94),
                  borderRadius: BorderRadius.circular(SigRadii.panel),
                  border: Border.all(color: p.gold, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: p.gold.withValues(alpha: 0.35),
                      blurRadius: 18,
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        spinPaidText(lines),
                        maxLines: 1,
                        style: SigType.headline.copyWith(
                          color: p.text,
                          fontSize: 30,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    if (note != null)
                      Text(
                        note,
                        textAlign: TextAlign.center,
                        style: SigType.body.copyWith(color: p.gold),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return Semantics(
      liveRegion: plate >= 1,
      label: plate >= 1
          ? 'You won ${RewardArt.summary(lines)}${note == null ? '' : '. $note'}'
          : null,
      child: Stack(clipBehavior: Clip.none, children: children),
    );
  }

  static const double _plateHeight = 78;

  static Offset _bezier(Offset a, Offset b, Offset c, double t) {
    final u = 1 - t;
    return a * (u * u) + b * (2 * u * t) + c * (t * t);
  }
}
