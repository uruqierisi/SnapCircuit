import 'dart:ui';

/// A tile's resting art rasterised once and redrawn as an image (TDD §9).
///
/// Vector conduits, glows and lock plates are costly to rasterise every
/// frame on a 7×7 board; while a tile is at rest its art does not change,
/// so it is recorded at device resolution and blitted. Anything moving
/// (rotation, power fade, refusal shake, win flourish) is painted live.
final class TileRaster {
  static final Paint _blit = Paint()..filterQuality = FilterQuality.medium;

  /// Extra room around the tile, as a fraction of its size, for glows that
  /// bleed past the tile edge.
  static const double margin = 0.2;

  Image? _image;
  Object? _key;

  /// Draws the art for [key] in a tile of side [size]. [paint] records the
  /// art into a tile-sized canvas when [key] changed since the last call.
  void draw(
    Canvas canvas,
    double size,
    double pixelRatio,
    Object key,
    void Function(Canvas canvas) paint,
  ) {
    final fullKey = (key, size, pixelRatio);
    var image = _image;
    if (image == null || fullKey != _key) {
      final pad = size * margin;
      final recorder = PictureRecorder();
      final c = Canvas(recorder)
        ..scale(pixelRatio)
        ..translate(pad, pad);
      paint(c);
      final picture = recorder.endRecording();
      final px = ((size + 2 * pad) * pixelRatio).ceil();
      image = picture.toImageSync(px, px);
      picture.dispose();
      _image?.dispose();
      _image = image;
      _key = fullKey;
    }
    final pad = size * margin;
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      Rect.fromLTWH(-pad, -pad, size + 2 * pad, size + 2 * pad),
      _blit,
    );
  }

  /// Releases the cached image.
  void dispose() {
    _image?.dispose();
    _image = null;
    _key = null;
  }
}
