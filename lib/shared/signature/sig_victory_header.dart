import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/app/theme/victory_tones.dart';
import 'package:snap_circuit/game/levels/level_prestige.dart';
import 'package:snap_circuit/shared/signature/sig_icons.dart';
import 'package:snap_circuit/shared/signature/sig_ink.dart';
import 'package:snap_circuit/shared/signature/sig_mascot_emote.dart';
import 'package:snap_circuit/shared/signature/sig_victory_impact.dart';

/// The victory title on its illustrated ribbon (Phase 18.11). The ribbon
/// colour is the prestige's: blue, orange or violet; the title stays on
/// screen for the whole result.
class SigVictoryRibbon extends StatelessWidget {
  const SigVictoryRibbon({
    required this.art,
    required this.title,
    required this.width,
    super.key,
  });

  final String art;
  final String title;
  final double width;

  /// Height of the ribbon box for [width]: the art's painted band.
  static double heightFor(double width) => width * 0.45;

  /// Decoded width: sharp at about 260 dp on a 2.6× screen.
  static const int decode = 512;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    label: title,
    excludeSemantics: true,
    child: SizedBox(
      width: width,
      height: heightFor(width),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image(
            image: ResizeImage(AssetImage(art), width: decode),
            fit: BoxFit.fitWidth,
            filterQuality: FilterQuality.medium,
            gaplessPlayback: true,
          ),
          // The cloth's straight band, between the curled ends.
          Positioned(
            left: width * 0.17,
            right: width * 0.17,
            top: heightFor(width) * 0.1,
            bottom: heightFor(width) * 0.44,
            child: FittedBox(
              child: Text(
                title,
                maxLines: 1,
                style: SigType.headline.copyWith(
                  // Fixed white on the ribbon's deep cloth (both themes).
                  color: VictoryTones.onRibbon,
                  fontSize: 26,
                  shadows: const [
                    Shadow(
                      color: VictoryTones.ribbonShadow,
                      offset: Offset(0, 1.5),
                      blurRadius: 2,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Three stars over the panel's edge: earned ones land as illustrated
/// gold stars with a halo in the prestige [tone]; for super hard the
/// halo twinkles. [k] is each star's 0…1 landing progress.
class SigVictoryStars extends StatelessWidget {
  const SigVictoryStars({
    required this.palette,
    required this.tone,
    required this.stars,
    required this.progress,
    required this.time,
    this.twinkle = false,
    this.still = false,
    this.prestige = LevelPrestige.normal,
    this.impacts = const [0, 0, 0],
    this.surge = 0,
    super.key,
  });

  final SignaturePalette palette;
  final VictoryTone tone;
  final int stars;

  /// Prestige of the win (spark count and the Super Hard overcharge).
  final LevelPrestige prestige;

  /// Impact progress 0…1 of each star (see [SigVictoryImpact]).
  final List<double> impacts;

  /// Super Hard overcharge progress 0…1.
  final double surge;

  /// Landing progress of each of the three stars.
  final List<double> progress;
  final double time;
  final bool twinkle;
  final bool still;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$stars of 3 stars',
    excludeSemantics: true,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        _row(),
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              painter: SigVictoryImpact(
                tone: tone,
                prestige: prestige,
                impacts: impacts,
                surge: surge,
                time: time,
              ),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _row() => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    crossAxisAlignment: CrossAxisAlignment.end,
    children: [
      for (var i = 0; i < 3; i++)
        Padding(
          padding: EdgeInsets.only(bottom: i == 1 ? 18 : 0, left: 2, right: 2),
          child: _Star(
            palette: palette,
            tone: tone,
            earned: i < stars,
            k: progress[i],
            size: i == 1 ? 80 : 64,
            time: time + i * 0.4,
            twinkle: twinkle && !still,
          ),
        ),
    ],
  );
}

class _Star extends StatelessWidget {
  const _Star({
    required this.palette,
    required this.tone,
    required this.earned,
    required this.k,
    required this.size,
    required this.time,
    required this.twinkle,
  });

  final SignaturePalette palette;
  final VictoryTone tone;
  final bool earned;
  final double k;
  final double size;
  final double time;
  final bool twinkle;

  /// Decoded width of the star art (largest star about 80 dp).
  static const int decode = 256;

  @override
  Widget build(BuildContext context) {
    final pop = earned ? SigMotion.popCurve.transform(k) : 0.0;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          SigArt(
            size: size * 0.86,
            draw: (c) => SigIcons.star(c, palette, fill: 0),
          ),
          if (earned && k > 0) ...[
            CustomPaint(
              size: Size.square(size),
              painter: _Halo(tone: tone, k: pop, time: time, twinkle: twinkle),
            ),
            Transform.rotate(
              angle: (1 - k) * -0.8,
              child: Transform.scale(
                scale: 0.3 + 0.7 * pop,
                child: Image(
                  image: ResizeImage(
                    AssetImage(ArtAssets.reward('star')),
                    width: decode,
                  ),
                  width: size,
                  height: size,
                  filterQuality: FilterQuality.medium,
                  gaplessPlayback: true,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Halo extends CustomPainter {
  _Halo({
    required this.tone,
    required this.k,
    required this.time,
    required this.twinkle,
  });

  final VictoryTone tone;
  final double k;
  final double time;
  final bool twinkle;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width * 0.62;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(
          colors: [
            tone.bright.withValues(alpha: 0.5 * k),
            tone.bright.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
    if (!twinkle) return;
    for (var i = 0; i < 3; i++) {
      final a = time * 0.9 + i * 2.1;
      MascotEmotes.twinkle(
        canvas,
        c + Offset(math.cos(a), math.sin(a)) * size.width * 0.5,
        size.width * 0.08 * k,
        time * 0.7 + i / 3,
      );
    }
  }

  @override
  bool shouldRepaint(_Halo old) =>
      old.k != k || old.time != time || old.tone != tone;
}
