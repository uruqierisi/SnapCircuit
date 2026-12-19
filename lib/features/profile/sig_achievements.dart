import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/app/theme/medal_colors.dart';
import 'package:snap_circuit/game/progression/achievements.dart';

/// Achievement medals (Phase 17.7): a metal medal per achievement whose
/// tier shows in its metal, with a ring filling toward the next goal and
/// the real count under it.
class SigAchievements extends StatelessWidget {
  const SigAchievements({
    required this.palette,
    required this.statuses,
    super.key,
  });

  final SignaturePalette palette;
  final List<AchievementStatus> statuses;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final width = (box.maxWidth - 3 * 8) / 4;
      return Wrap(
        spacing: 8,
        runSpacing: 10,
        children: [
          for (final s in statuses)
            SizedBox(
              width: width,
              child: _Medal(palette: palette, status: s),
            ),
        ],
      );
    },
  );
}

class _Medal extends StatelessWidget {
  const _Medal({required this.palette, required this.status});

  final SignaturePalette palette;
  final AchievementStatus status;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final s = status;
    final a = s.achievement;
    final next = s.next;
    final previous = s.tier.index == 0 ? 0 : a.goals[s.tier.index - 1];
    final share = next == null
        ? 1.0
        : ((s.value - previous) / (next - previous)).clamp(0.0, 1.0);
    final tierName = switch (s.tier) {
      AchievementTier.none => 'not earned yet',
      AchievementTier.bronze => 'bronze',
      AchievementTier.silver => 'silver',
      AchievementTier.gold => 'gold',
    };
    return Semantics(
      container: true,
      label:
          '${a.title}, $tierName, ${s.value} ${a.unit}'
          '${next == null ? '' : ', next at $next'}',
      excludeSemantics: true,
      child: Column(
        children: [
          AspectRatio(
            aspectRatio: 1,
            child: CustomPaint(
              painter: _MedalPainter(p, s.tier, share),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: _Emblem(metric: a.metric, earned: s.tier.index > 0),
              ),
            ),
          ),
          const SizedBox(height: 4),
          // One word per line, each shrinking to fit rather than breaking
          // mid-word on narrow phones ("Perfectionist" at 320 dp).
          for (final word in a.title.split(' '))
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                word,
                maxLines: 1,
                style: SigType.label.copyWith(color: p.text, fontSize: 11),
              ),
            ),
          Text(
            next == null ? '${s.value}' : '${s.value} / $next',
            style: SigType.label.copyWith(color: p.textMuted, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

/// The achievement's own illustration (Phase 18B). Not earned yet: the
/// same emblem without colour, so the goal is visible but clearly locked.
class _Emblem extends StatelessWidget {
  const _Emblem({required this.metric, required this.earned});

  final AchievementMetric metric;
  final bool earned;

  static String nameOf(AchievementMetric metric) => switch (metric) {
    AchievementMetric.levels => 'circuit_runner',
    AchievementMetric.perfect => 'perfectionist',
    AchievementMetric.stars => 'star_collector',
    AchievementMetric.devices => 'device_collector',
    AchievementMetric.emblems => 'world_powerer',
    AchievementMetric.wins => 'spark_veteran',
    AchievementMetric.spins => 'lucky_spinner',
    AchievementMetric.looks => 'style_maker',
  };

  /// Luminance weights (Rec. 709): colour to grey.
  static const List<double> _grey = [
    0.2126, 0.7152, 0.0722, 0, 0, //
    0.2126, 0.7152, 0.0722, 0, 0, //
    0.2126, 0.7152, 0.0722, 0, 0, //
    0, 0, 0, 1, 0,
  ];

  @override
  Widget build(BuildContext context) {
    final image = Image(
      image: ResizeImage(
        AssetImage(ArtAssets.achievement(nameOf(metric))),
        width: 192,
      ),
      filterQuality: FilterQuality.medium,
      gaplessPlayback: true,
    );
    if (earned) return image;
    return Opacity(
      opacity: 0.55,
      child: ColorFiltered(
        colorFilter: const ColorFilter.matrix(_grey),
        child: image,
      ),
    );
  }
}

class _MedalPainter extends CustomPainter {
  _MedalPainter(this.p, this.tier, this.share);

  final SignaturePalette p;
  final AchievementTier tier;
  final double share;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    final ring = r * 0.1;
    // Progress ring toward the next goal.
    canvas.drawCircle(
      c,
      r - ring / 2,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = ring
        ..color = p.surfaceHigh,
    );
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r - ring / 2),
      -math.pi / 2,
      2 * math.pi * share,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = ring
        ..color = p.accent,
    );
    final disc = r - ring * 1.8;
    final metal = switch (tier) {
      AchievementTier.none => null,
      AchievementTier.bronze => MedalColors.bronze,
      AchievementTier.silver => MedalColors.silver,
      AchievementTier.gold => MedalColors.gold,
    };
    if (metal == null) {
      canvas.drawCircle(
        c,
        disc,
        Paint()..color = p.dark ? p.surfaceHigh : p.surfaceEdge,
      );
      canvas.drawCircle(
        c,
        disc * 0.82,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = p.textMuted.withValues(alpha: 0.4),
      );
      return;
    }
    final (face, shade) = metal;
    final rect = Rect.fromCircle(center: c, radius: disc);
    canvas.drawCircle(
      c.translate(0, disc * 0.06),
      disc,
      Paint()..color = shade,
    );
    canvas.drawCircle(
      c,
      disc,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [face, shade],
        ).createShader(rect),
    );
    canvas.drawCircle(
      c,
      disc * 0.8,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = disc * 0.06
        ..color = face.withValues(alpha: 0.9),
    );
    canvas.drawArc(
      rect.deflate(disc * 0.12),
      math.pi * 1.1,
      math.pi * 0.4,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = disc * 0.07
        ..color = p.core.withValues(alpha: 0.7),
    );
  }

  @override
  bool shouldRepaint(_MedalPainter old) =>
      old.tier != tier || old.share != share || old.p != p;
}
