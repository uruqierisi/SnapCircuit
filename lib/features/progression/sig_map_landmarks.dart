import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/app/theme/art_tones.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/game/levels/campaign_structure.dart';
import 'package:snap_circuit/game/progression/campaign_sectors.dart';
import 'package:snap_circuit/game/progression/progress_view.dart';

/// Scenery beside one checkpoint of the map (Phase 18.11), placed in the
/// open space the winding trace leaves: a landmark low on the left (a
/// beacon tower, or a star pedestal on alternate checkpoints) that lights
/// up once the checkpoint is complete, and the current world's island
/// drifting on the far side. Decoration only: it ignores touches and is
/// hidden from screen readers.
class SigMapLandmarks extends StatelessWidget {
  const SigMapLandmarks({
    required this.palette,
    required this.sector,
    required this.progress,
    required this.time,
    super.key,
  });

  final SignaturePalette palette;

  /// 0-based checkpoint (10 levels).
  final int sector;
  final ProgressView progress;
  final double time;

  static const double _landmark = 96;
  static const double _island = 92;

  /// Image decode width for every map decoration.
  static const int decode = 288;

  int get _first => sector * CampaignSectors.size + 1;

  /// The art the map's decorations draw for [sector], to precache.
  static List<String> artFor(int sector) => [
    sector.isEven ? ArtAssets.beacon : ArtAssets.signpost,
    ArtAssets.world(
      CampaignStructure.worldOf(sector * CampaignSectors.size + 1),
    ),
  ];

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final w = box.maxWidth;
      final done = progress.isCompleted(_first + CampaignSectors.size - 1);
      final (got, most) = progress.sectorStars(sector);
      final lit = sector.isEven ? done : most > 0 && got == most;
      final bob = math.sin(time * 2 * math.pi / 6 + sector) * 5;
      // The island alternates sides with the landmark's spare corner.
      final islandAt = sector.isEven
          ? Offset(w * 0.82, 400)
          : Offset(w * 0.19, 236);
      return IgnorePointer(
        child: ExcludeSemantics(
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: islandAt.dx - _island / 2,
                top: islandAt.dy - _island / 2 + bob,
                width: _island,
                height: _island,
                child: Opacity(
                  opacity: palette.dark ? 0.8 : 0.9,
                  child: _art(artFor(sector)[1]),
                ),
              ),
              Positioned(
                left: w * 0.17 - _landmark / 2,
                top: 600 - _landmark / 2,
                width: _landmark,
                height: _landmark,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    if (lit)
                      Positioned.fill(
                        child: CustomPaint(
                          painter: _Glow(
                            at: Offset(0.5, sector.isEven ? 0.22 : 0.14),
                            colour: sector.isEven
                                ? ArtTones.energy
                                : ArtTones.starEye,
                            pulse: 0.5 + 0.5 * math.sin(time * 2.4),
                          ),
                        ),
                      ),
                    Positioned.fill(
                      child: Opacity(
                        opacity: lit ? 1 : 0.6,
                        child: _art(artFor(sector)[0], dim: !lit),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    },
  );

  Widget _art(String path, {bool dim = false}) {
    Widget image = Image.asset(
      path,
      cacheWidth: decode,
      gaplessPlayback: true,
      filterQuality: FilterQuality.medium,
    );
    if (dim) {
      image = ColorFiltered(
        colorFilter: const ColorFilter.matrix(ArtTones.unpowered),
        child: image,
      );
    }
    if (palette.dark) {
      image = ColorFiltered(
        colorFilter: const ColorFilter.matrix(ArtTones.night),
        child: image,
      );
    }
    return image;
  }
}

/// A soft light at a landmark's lamp (fractions of its box).
class _Glow extends CustomPainter {
  _Glow({required this.at, required this.colour, required this.pulse});

  final Offset at;
  final Color colour;
  final double pulse;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(at.dx * size.width, at.dy * size.height);
    final r = size.width * (0.28 + 0.05 * pulse);
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(
          colors: [
            colour.withValues(alpha: 0.55 + 0.25 * pulse),
            colour.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
  }

  @override
  bool shouldRepaint(_Glow old) =>
      old.pulse != pulse || old.at != at || old.colour != colour;
}
