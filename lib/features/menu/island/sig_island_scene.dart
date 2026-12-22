import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/app/art/graded_image.dart';
import 'package:snap_circuit/app/theme/art_tones.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/features/menu/island/island_clouds.dart';
import 'package:snap_circuit/features/menu/island/island_effects.dart';
import 'package:snap_circuit/features/menu/island/island_layout.dart';
import 'package:snap_circuit/features/menu/island/island_life.dart';
import 'package:snap_circuit/features/menu/island/island_power.dart';
import 'package:snap_circuit/features/menu/island/island_shade.dart';
import 'package:snap_circuit/features/menu/island/world_spots.dart';
import 'package:snap_circuit/shared/signature/sig_mascot.dart';

/// The living Home environment (Phase 18.2, D-074): a floating power
/// island in the sky. Day sky in Light mode, night sky and lamp-lit island
/// in Dark mode. The island grows buildings with real campaign progress,
/// its reactor charges with the current world, the current world's island
/// floats in the distance, and Ohmi the robot lives on the plaza.
///
/// Performance: the sky, the distant island and the island with its
/// buildings are static layers in their own repaint boundaries; the float
/// only moves them. One ticker drives the light layer and the float, and
/// stops with [still] (reduced motion) or when the Home tab is not built.
class SigIslandScene extends StatefulWidget {
  const SigIslandScene({
    required this.progress,
    required this.dark,
    this.still = false,
    this.onMascotTap,
    this.islandCentre = 0.52,
    super.key,
  });

  final IslandProgress progress;
  final bool dark;
  final bool still;
  final VoidCallback? onMascotTap;

  /// Vertical centre of the island as a share of the scene height.
  final double islandCentre;

  @override
  State<SigIslandScene> createState() => _SigIslandSceneState();
}

class _SigIslandSceneState extends State<SigIslandScene>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_onTick);
  final ValueNotifier<double> _time = ValueNotifier(4.2);

  @override
  void initState() {
    super.initState();
    if (!widget.still) unawaited(_ticker.start());
  }

  @override
  void didUpdateWidget(SigIslandScene old) {
    super.didUpdateWidget(old);
    if (widget.still && _ticker.isActive) _ticker.stop();
    if (!widget.still && !_ticker.isActive) unawaited(_ticker.start());
  }

  @override
  void dispose() {
    _ticker.dispose();
    _time.dispose();
    super.dispose();
  }

  void _onTick(Duration elapsed) =>
      _time.value = 4.2 + elapsed.inMicroseconds / 1e6;

  /// Art in the night grade in Dark mode, graded once when decoded.
  ImageProvider _art(ImageProvider image) =>
      widget.dark ? GradedImage(image, ArtTones.night) : image;

  /// Ohmi, animated with drawn eyes, keeps a small grading layer.
  Widget _graded(Widget child) => widget.dark
      ? ColorFiltered(
          colorFilter: const ColorFilter.matrix(ArtTones.night),
          child: child,
        )
      : child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth;
        final h = box.maxHeight;
        final size = math.min(w * 1.02, h * 0.62);
        final left = (w - size) / 2;
        final top = h * widget.islandCentre - size * 0.5;
        return Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            Positioned.fill(
              child: RepaintBoundary(
                child: Image.asset(
                  widget.dark ? ArtAssets.skyNight : ArtAssets.skyDay,
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                ),
              ),
            ),
            _clouds(front: false),
            _Float(
              time: _time,
              period: 9,
              amplitude: w * 0.01,
              // Lower right, in the open sky beside the cliff: clear of the
              // side buttons above and the Journey card below.
              left: w * 0.73,
              top: h * 0.615,
              child: RepaintBoundary(
                child: CustomPaint(
                  // Each restored sector lights a landmark (Phase 18F).
                  foregroundPainter: WorldSpotsPainter(
                    world: widget.progress.world,
                    power: widget.progress.power,
                    time: _time,
                  ),
                  child: RepaintBoundary(
                    // The image stays cached while the landmarks pulse.
                    child: Image(
                      image: _art(
                        ResizeImage(
                          AssetImage(ArtAssets.world(widget.progress.world)),
                          width: (w * 0.22 * 2).round(),
                        ),
                      ),
                      width: w * 0.22,
                      opacity: AlwaysStoppedAnimation(widget.dark ? 0.7 : 0.85),
                      gaplessPlayback: true,
                    ),
                  ),
                ),
              ),
            ),
            _Float(
              time: _time,
              period: 6,
              amplitude: size * 0.008,
              left: left,
              top: top,
              child: SizedBox(
                width: size,
                height: size,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned.fill(
                      child: RepaintBoundary(child: _island(size)),
                    ),
                    Positioned.fill(
                      child: IgnorePointer(
                        child: RepaintBoundary(
                          child: CustomPaint(
                            painter: IslandShadePainter(
                              power: widget.progress.power,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned.fill(
                      child: IgnorePointer(
                        child: RepaintBoundary(
                          child: CustomPaint(
                            painter: IslandPowerPainter(
                              time: _time,
                              power: widget.progress.power,
                              night: widget.dark,
                              occupied: {
                                for (final b in widget.progress.built) b.pad,
                              },
                            ),
                            foregroundPainter: IslandEffectsPainter(
                              time: _time,
                              charge: widget.progress.worldCharge,
                              night: widget.dark,
                              power: widget.progress.power,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned.fill(
                      child: IslandLife(
                        built: widget.progress.built,
                        size: size,
                        time: _time,
                        night: widget.dark,
                      ),
                    ),
                    _mascot(size),
                  ],
                ),
              ),
            ),
            _clouds(front: true),
          ],
        );
      },
    );
  }

  Widget _clouds({required bool front}) => Positioned.fill(
    child: IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          painter: IslandCloudsPainter(
            time: _time,
            night: widget.dark,
            front: front,
          ),
        ),
      ),
    ),
  );

  /// The island and the buildings it has earned, back pads first.
  Widget _island(double size) {
    final propW = size * IslandSpots.propWidth;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: Image(
            image: ArtAssets.islandImage(dark: widget.dark),
            // Source size (1024 px), the provider precached at launch.
            gaplessPlayback: true,
          ),
        ),
        for (final prop in widget.progress.built)
          Positioned(
            left: prop.pad.centre.dx * size - propW / 2,
            top: prop.pad.centre.dy * size - propW * 0.78,
            width: propW,
            height: propW,
            child: Image(
              image: _art(
                ResizeImage(
                  // The turbine's rotor turns in the live layer.
                  AssetImage(
                    prop == IslandProp.turbine
                        ? ArtAssets.propTower
                        : ArtAssets.prop(prop.name),
                  ),
                  width: (propW * 2).round(),
                ),
              ),
              gaplessPlayback: true,
            ),
          ),
      ],
    );
  }

  Widget _mascot(double size) {
    final mh = size * IslandSpots.mascotHeight;
    const feet = IslandSpots.mascotFeet;
    return Positioned(
      left: feet.dx * size - mh / 2,
      top: feet.dy * size - mh * 0.97,
      width: mh,
      height: mh,
      child: _graded(
        SigMascot(
          height: mh,
          still: widget.still,
          onTap: widget.onMascotTap,
          drowsyAfter: SigMotion.mascotDrowsy,
        ),
      ),
    );
  }
}

/// Floats [child] up and down on the shared clock; only moves its layer.
class _Float extends StatelessWidget {
  const _Float({
    required this.time,
    required this.period,
    required this.amplitude,
    required this.left,
    required this.top,
    required this.child,
  });

  final ValueListenable<double> time;
  final double period;
  final double amplitude;
  final double left;
  final double top;
  final Widget child;

  @override
  Widget build(BuildContext context) => Positioned(
    left: left,
    top: top,
    child: ValueListenableBuilder<double>(
      valueListenable: time,
      builder: (context, t, child) => Transform.translate(
        offset: Offset(0, math.sin(t * 2 * math.pi / period) * amplitude),
        child: child,
      ),
      child: child,
    ),
  );
}
