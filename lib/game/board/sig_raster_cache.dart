import 'dart:ui';

/// One cached raster of a static part of the board (Phase 18D Part 2).
///
/// Impeller keeps no raster cache, so a board drawn from about a hundred
/// tile rasters and a blurred tray shadow cost the OPPO A72's GPU most of
/// a frame every frame, even with nothing moving (the resting victory
/// screen ran at 28 fps). While a part is static, [draw] renders it once
/// into an image at the device pixel ratio, pixel-aligned, and then only
/// blits that image; it renders again as soon as the [key] changes.
final class SigRasterCache {
  SigRasterCache({required this.pixelRatio});

  final double pixelRatio;
  Image? _image;
  Object? _key;
  Rect? _bounds;

  /// Whether an image is held (for tests).
  bool get holdsImage => _image != null;

  /// Draws what [paint] draws inside [bounds] (logical coordinates), from
  /// the cached image when [key] and [bounds] are unchanged.
  void draw(
    Canvas canvas,
    Rect bounds,
    Object key,
    void Function(Canvas canvas) paint,
  ) {
    final dst = _snap(bounds);
    var image = _image;
    if (image == null || _key != key || _bounds != dst) {
      image?.dispose();
      image = _render(dst, paint);
      _image = image;
      _key = key;
      _bounds = dst;
    }
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      dst,
      Paint()..filterQuality = FilterQuality.medium,
    );
  }

  /// [bounds] grown to whole device pixels, so the image maps 1:1.
  Rect _snap(Rect bounds) {
    double down(double v) => (v * pixelRatio).floorToDouble() / pixelRatio;
    double up(double v) => (v * pixelRatio).ceilToDouble() / pixelRatio;
    return Rect.fromLTRB(
      down(bounds.left),
      down(bounds.top),
      up(bounds.right),
      up(bounds.bottom),
    );
  }

  Image _render(Rect dst, void Function(Canvas canvas) paint) {
    final rec = PictureRecorder();
    final canvas = Canvas(rec)
      ..scale(pixelRatio)
      ..translate(-dst.left, -dst.top);
    paint(canvas);
    final picture = rec.endRecording();
    final image = picture.toImageSync(
      (dst.width * pixelRatio).round(),
      (dst.height * pixelRatio).round(),
    );
    picture.dispose();
    return image;
  }

  /// Frees the image.
  void dispose() {
    _image?.dispose();
    _image = null;
    _key = null;
    _bounds = null;
  }
}
