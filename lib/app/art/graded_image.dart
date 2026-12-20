import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

/// An image with a colour matrix baked in once, when it is decoded
/// (Phase 18D Part 2). Grading art with a `ColorFiltered` widget costs an
/// offscreen layer on every frame it animates under; on the OPPO A72 the
/// four night-graded Home layers alone held Home at 52 fps. For an affine
/// matrix that leaves alpha untouched (as [ArtTones.night] does), grading
/// each image before compositing gives the same pixels as grading the
/// composite, so the result looks the same at a fraction of the cost.
@immutable
class GradedImage extends ImageProvider<GradedImageKey> {
  const GradedImage(this.base, this.matrix);

  /// The ungraded image (asset, resized asset, ...).
  final ImageProvider base;

  /// 5×4 colour matrix, as for [ColorFilter.matrix].
  final List<double> matrix;

  @override
  Future<GradedImageKey> obtainKey(ImageConfiguration configuration) async {
    final key = await base.obtainKey(configuration);
    return GradedImageKey(key, matrix);
  }

  @override
  ImageStreamCompleter loadImage(
    GradedImageKey key,
    ImageDecoderCallback decode,
  ) => OneFrameImageStreamCompleter(
    _grade(key),
    informationCollector: () => [
      DiagnosticsProperty<ImageProvider>('Base image', base),
    ],
  );

  Future<ImageInfo> _grade(GradedImageKey key) async {
    final source = await _resolve(base);
    try {
      final image = source.image;
      final recorder = ui.PictureRecorder();
      Canvas(recorder).drawImage(
        image,
        Offset.zero,
        Paint()..colorFilter = ColorFilter.matrix(key.matrix),
      );
      final picture = recorder.endRecording();
      try {
        final graded = await picture.toImage(image.width, image.height);
        return ImageInfo(image: graded, scale: source.scale);
      } finally {
        picture.dispose();
      }
    } finally {
      source.dispose();
    }
  }

  /// The first frame of [provider], as an [ImageInfo] the caller owns.
  static Future<ImageInfo> _resolve(ImageProvider provider) {
    final done = Completer<ImageInfo>();
    final stream = provider.resolve(ImageConfiguration.empty);
    late final ImageStreamListener listener;
    listener = ImageStreamListener(
      (info, _) {
        stream.removeListener(listener);
        if (!done.isCompleted) done.complete(info.clone());
      },
      onError: (Object error, StackTrace? stack) {
        stream.removeListener(listener);
        if (!done.isCompleted) done.completeError(error, stack);
      },
    );
    stream.addListener(listener);
    return done.future;
  }

  @override
  bool operator ==(Object other) =>
      other is GradedImage &&
      other.base == base &&
      listEquals(other.matrix, matrix);

  @override
  int get hashCode => Object.hash(base, Object.hashAll(matrix));

  @override
  String toString() => 'GradedImage($base)';
}

/// Cache key of a [GradedImage]: the base image's key and the matrix.
@immutable
class GradedImageKey {
  const GradedImageKey(this.base, this.matrix);

  final Object base;
  final List<double> matrix;

  @override
  bool operator ==(Object other) =>
      other is GradedImageKey &&
      other.base == base &&
      listEquals(other.matrix, matrix);

  @override
  int get hashCode => Object.hash(base, Object.hashAll(matrix));
}
