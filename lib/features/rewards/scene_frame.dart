import 'package:flutter/material.dart';
import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';

/// Where a scene backdrop lands on screen (Phase 18C). Backdrops cover
/// the screen (cropped at the sides on tall phones), so a fixture painted
/// into the art, such as the spin chamber's ring or the crate bay's
/// platform, is found by mapping its fraction of the image to the screen.
/// Nothing is placed at fixed coordinates for one resolution.
@immutable
class SceneFrame {
  SceneFrame(
    Size screen, {
    double aspect = SceneFixtures.portraitAspect,
    double zoom = 1,
  }) : image = _zoomed(_cover(screen, aspect), zoom);

  /// A backdrop placed at [image] (screen rectangle), for scenes that
  /// lay the art out around their own reserved regions.
  const SceneFrame.fromRect(this.image);

  /// [zoom] > 1 enlarges the art about its top centre, pushing the lower
  /// fixtures down and cropping the empty floor (crate bay).
  static Rect _zoomed(Rect r, double zoom) => Rect.fromLTWH(
    r.center.dx - r.width * zoom / 2,
    r.top,
    r.width * zoom,
    r.height * zoom,
  );

  /// The backdrop's rectangle on screen (may extend past the edges).
  final Rect image;

  static Rect _cover(Size s, double aspect) {
    final byHeight = s.height * aspect >= s.width;
    final w = byHeight ? s.height * aspect : s.width;
    final h = byHeight ? s.height : s.width / aspect;
    return Rect.fromCenter(center: s.center(Offset.zero), width: w, height: h);
  }

  /// The screen point of image fraction ([fx], [fy]).
  Offset at(double fx, double fy) =>
      Offset(image.left + fx * image.width, image.top + fy * image.height);

  Offset point(Offset f) => at(f.dx, f.dy);

  /// A length given as a fraction of the image width.
  double w(double f) => f * image.width;
}

/// Fixture positions measured on the Phase 18C backdrops (fractions of
/// the image; see `docs/PHASE18C_ASSET_MANIFEST.md`).
abstract final class SceneFixtures {
  /// Portrait backdrops are 1024 × 1536.
  static const double portraitAspect = 1024 / 1536;

  /// The store workshop is 1200 × 800; its marble counter top runs from
  /// 0.68 (back edge) to 0.79 (front edge) of the height.
  static const double workshopAspect = 1.5;
  static const double workshopCounter = 0.735;

  /// Spin chamber: the ring recess in the back wall (centre, inner and
  /// outer radius as width fractions), the prize plinth top, and the two
  /// glowing conduits down the side walls.
  static const Offset spinRing = Offset(0.5, 0.375);
  static const double spinRingInner = 0.22;
  static const double spinRingOuter = 0.295;
  static const Offset spinPlinth = Offset(0.5, 0.628);
  static const double spinPlinthWidth = 0.42;
  static const List<double> spinConduits = [0.1875, 0.8125];
  static const double spinConduitTop = 0.1;
  static const double spinConduitBottom = 0.69;

  /// Crate bay: the charging platform's top surface (centre and width)
  /// and its seven rim lights.
  static const Offset bayPlatform = Offset(0.5, 0.558);
  static const double bayPlatformWidth = 0.61;
  static const List<Offset> bayLights = [
    Offset(0.301, 0.614),
    Offset(0.361, 0.62),
    Offset(0.428, 0.624),
    Offset(0.5, 0.625),
    Offset(0.569, 0.624),
    Offset(0.637, 0.621),
    Offset(0.697, 0.614),
  ];

  /// Discovery lab: the activation platform top, its cable sockets and
  /// the ceiling ring lamp.
  static const Offset labPlatform = Offset(0.5, 0.5);
  static const double labPlatformWidth = 0.515;
  static const List<Offset> labSockets = [
    Offset(0.23, 0.535),
    Offset(0.77, 0.535),
  ];
  static const Offset labLamp = Offset(0.5, 0.08);
  static const double labLampWidth = 0.45;
}

/// A full-bleed scene backdrop with soft dark bands at the top and the
/// bottom, so titles and buttons read over the art.
class SceneBackdrop extends StatelessWidget {
  const SceneBackdrop({
    required this.scene,
    this.top = 0.5,
    this.bottom = 0.6,
    this.dim = 0,
    this.zoom = 1,
    this.aspect = SceneFixtures.portraitAspect,
    this.placed,
    super.key,
  });

  /// Where the art goes, when the scene placed it itself
  /// ([SceneFrame.fromRect]); otherwise it covers the screen.
  final Rect? placed;

  /// The art's width / height.
  final double aspect;

  /// As [SceneFrame.zoom]; use the same value for the scene's frame.
  final double zoom;

  /// File name under `assets/art/scenes/`.
  final String scene;

  /// Strength of the top and bottom bands, 0…1.
  final double top;
  final double bottom;

  /// Extra overall dimming, 0…1 (focus on a reward).
  final double dim;

  /// Decoded width: sharp on a 2.75× phone without decoding past the art.
  static const int decode = 1024;

  static ImageProvider image(String scene) =>
      ResizeImage(AssetImage(ArtAssets.scene(scene)), width: decode);

  @override
  Widget build(BuildContext context) {
    final shade = SignaturePalette.darkMode.backgroundTop;
    return Stack(
      fit: StackFit.expand,
      children: [
        ColoredBox(color: shade),
        LayoutBuilder(
          builder: (context, box) {
            final r =
                placed ??
                SceneFrame(box.biggest, zoom: zoom, aspect: aspect).image;
            return Stack(
              children: [
                Positioned.fromRect(
                  rect: r,
                  child: Image(
                    image: image(scene),
                    fit: BoxFit.fill,
                    filterQuality: FilterQuality.medium,
                    gaplessPlayback: true,
                  ),
                ),
                // A placed backdrop narrower than the screen fades out
                // at its sides.
                if (placed != null && r.left > 0)
                  for (final left in [true, false])
                    Positioned(
                      left: left ? r.left - 1 : r.right - r.width * 0.12,
                      width: r.width * 0.12 + 1,
                      top: r.top,
                      height: r.height,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: left
                                ? Alignment.centerLeft
                                : Alignment.centerRight,
                            end: left
                                ? Alignment.centerRight
                                : Alignment.centerLeft,
                            colors: [shade, shade.withValues(alpha: 0)],
                          ),
                        ),
                      ),
                    ),
                // A placed backdrop may end above the screen's foot: it
                // fades into the shade instead of stopping on an edge.
                if (placed != null && r.bottom < box.maxHeight)
                  Positioned(
                    left: r.left,
                    width: r.width,
                    top: r.bottom - r.height * 0.18,
                    height: r.height * 0.18 + 1,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [shade.withValues(alpha: 0), shade],
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                shade.withValues(alpha: 0.85 * top),
                shade.withValues(alpha: 0),
                shade.withValues(alpha: 0),
                shade.withValues(alpha: 0.9 * bottom),
              ],
              stops: const [0, 0.2, 0.72, 1],
            ),
          ),
        ),
        if (dim > 0) ColoredBox(color: shade.withValues(alpha: 0.6 * dim)),
      ],
    );
  }
}
