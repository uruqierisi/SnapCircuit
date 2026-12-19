import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/features/rewards/reward_art.dart';
import 'package:snap_circuit/game/progression/reward_delta.dart';

/// Rewards emerging from a source and settling into readable rows
/// (Phase 18C): out of an open crate, a delivery hatch, a Journey pylon.
/// Each item arcs from [origin] to its slot inside [area], growing as it
/// travels, lands with a small bounce, and shows its exact quantity and
/// label on a plate. [k] 0…1 is the whole emergence (items staggered),
/// [gone] 0…1 the collection. Up to three items per row.
class SigRewardFan extends StatelessWidget {
  const SigRewardFan({
    required this.lines,
    required this.origin,
    required this.area,
    required this.k,
    required this.time,
    this.gone = 0,
    this.accent,
    this.maxItem = 112,
    super.key,
  });

  final List<RewardLine> lines;
  final Offset origin;
  final Rect area;
  final double k;
  final double time;
  final double gone;

  /// The plates' border (the crate tier's colour); gold when null.
  final Color? accent;
  final double maxItem;

  static const double _plateHeight = 46;
  static const double _stagger = 0.14;

  /// Progress of item [i] of [n] at overall progress [k].
  static double itemK(double k, int i, int n) {
    final span = 1 - _stagger * (n - 1).clamp(0, 5);
    return ((k - _stagger * i.clamp(0, 5)) / span).clamp(0.0, 1.0);
  }

  static int perRow(int n) => n <= 3 ? n : (n == 4 ? 2 : 3);

  @override
  Widget build(BuildContext context) {
    final n = lines.length;
    if (n == 0) return const SizedBox.shrink();
    const p = SignaturePalette.darkMode;
    final cols = perRow(n);
    final rows = (n / cols).ceil();
    final cell = Size(area.width / cols, area.height / rows);
    final art = math.min(
      maxItem,
      math.min(cell.width * 0.78, cell.height - _plateHeight - 8),
    );
    final children = <Widget>[];
    for (var i = 0; i < n; i++) {
      final row = i ~/ cols;
      final inRow = row == rows - 1 ? n - row * cols : cols;
      final col = i % cols;
      final slot = Offset(
        area.center.dx + (col - (inRow - 1) / 2) * cell.width,
        area.top + cell.height * row + (cell.height - _plateHeight) / 2 - 4,
      );
      final local = itemK(k, i, n);
      if (local <= 0) continue;
      final e = Curves.easeOutCubic.transform(local);
      final lift = Offset(
        (origin.dx + slot.dx) / 2,
        math.min(origin.dy, slot.dy) - art * 0.8,
      );
      final pos = _bezier(origin, lift, slot, e);
      final landed = local >= 1;
      final bounce = landed
          ? 1 + 0.025 * math.sin(time * 2.2 + i)
          : 0.35 + 0.65 * e + 0.15 * math.sin(local * math.pi);
      final size = art * bounce;
      final fade = (1 - gone).clamp(0.0, 1.0);
      children.add(
        Positioned(
          left: pos.dx - size / 2,
          top: pos.dy - size / 2 - gone * art * 0.5,
          width: size,
          height: size,
          child: Opacity(
            opacity: (local * 3).clamp(0.0, 1.0) * fade,
            child: Image(
              image: RewardArt.image(lines[i]),
              fit: BoxFit.contain,
              filterQuality: FilterQuality.medium,
            ),
          ),
        ),
      );
      final plate = ((local - 0.7) / 0.3).clamp(0.0, 1.0);
      children.add(
        Positioned(
          left: slot.dx - cell.width / 2 + 4,
          width: cell.width - 8,
          top: slot.dy + art / 2 + 2,
          child: Opacity(
            opacity: plate * fade,
            child: Center(
              child: _Plate(line: lines[i], accent: accent ?? p.gold),
            ),
          ),
        ),
      );
    }
    return Semantics(
      liveRegion: k >= 1,
      label: k >= 1 ? 'You got ${RewardArt.summary(lines)}' : null,
      child: Stack(clipBehavior: Clip.none, children: children),
    );
  }

  static Offset _bezier(Offset a, Offset b, Offset c, double t) {
    final u = 1 - t;
    return a * (u * u) + b * (2 * u * t) + c * (t * t);
  }
}

class _Plate extends StatelessWidget {
  const _Plate({required this.line, required this.accent});

  final RewardLine line;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    const p = SignaturePalette.darkMode;
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 2, 10, 4),
      decoration: BoxDecoration(
        color: p.surface.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(SigRadii.chip),
        border: Border.all(color: accent, width: 1.5),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              RewardArt.quantity(line),
              maxLines: 1,
              style: SigType.headline.copyWith(
                color: p.text,
                fontSize: 22,
                height: 1.1,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            Text(
              RewardArt.label(line),
              maxLines: 1,
              style: SigType.label.copyWith(
                color: p.textMuted,
                fontSize: 10,
                letterSpacing: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
