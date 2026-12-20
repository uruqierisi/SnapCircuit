import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// Paints [child] from one raster while it does not change (Phase 18D
/// Part 2).
///
/// Impeller keeps no raster cache: every frame the GPU draws every
/// shadow, gradient and glyph on screen again, even when only a spark
/// elsewhere moved. On the OPPO A72 the gameplay HUD alone cost about
/// 5 fps that way. Once [child] has not repainted for [quietFrames]
/// frames, this draws it once into an image at the device pixel ratio
/// and from then on blits that image. Any repaint inside [child] drops
/// the image at once and paints live again, so animations inside it
/// play exactly as before. A subtree with its own repaint boundary
/// (which repaints without telling this one) is always painted live.
class SigStill extends SingleChildRenderObjectWidget {
  const SigStill({super.child, this.enabled = true, super.key});

  /// Off: always paint [child] live.
  final bool enabled;

  /// Frames without a repaint before a snapshot is taken.
  static const int quietFrames = 6;

  @override
  RenderSigStill createRenderObject(BuildContext context) => RenderSigStill(
    pixelRatio: MediaQuery.devicePixelRatioOf(context),
    enabled: enabled,
  );

  @override
  void updateRenderObject(BuildContext context, RenderSigStill renderObject) {
    renderObject
      ..pixelRatio = MediaQuery.devicePixelRatioOf(context)
      ..enabled = enabled;
  }
}

class RenderSigStill extends RenderProxyBox {
  RenderSigStill({required double pixelRatio, required bool enabled})
    // Private fields cannot be initializing formals of named parameters.
    // ignore: prefer_initializing_formals
    : _pixelRatio = pixelRatio,
      // ignore: prefer_initializing_formals
      _enabled = enabled;

  double _pixelRatio;
  set pixelRatio(double value) {
    if (value == _pixelRatio) return;
    _pixelRatio = value;
    markNeedsPaint();
  }

  bool _enabled;
  set enabled(bool value) {
    if (value == _enabled) return;
    _enabled = value;
    markNeedsPaint();
  }

  ui.Image? _image;
  int _quiet = 0;
  bool _changed = true;
  bool _watching = false;
  bool _settling = false;

  /// Whether the last paint came from the snapshot (for tests).
  bool get showsSnapshot => _image != null;

  @override
  void markNeedsPaint() {
    if (!_settling) {
      _drop();
      _changed = true;
    }
    super.markNeedsPaint();
  }

  void _drop() {
    _image?.dispose();
    _image = null;
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (!_enabled || size.isEmpty) {
      _drop();
      super.paint(context, offset);
      return;
    }
    var image = _image;
    if (image == null && !_changed) {
      image = _image = _snapshot();
    }
    if (image == null) {
      super.paint(context, offset);
      _watch();
      return;
    }
    context.canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      offset & size,
      Paint()..filterQuality = FilterQuality.medium,
    );
  }

  /// Counts frames without a repaint; after [SigStill.quietFrames] the
  /// next paint takes the snapshot.
  void _watch() {
    if (_watching) return;
    _watching = true;
    _quiet = 0;
    _changed = false;
    SchedulerBinding.instance.addPostFrameCallback(_frameDone);
  }

  void _frameDone(Duration _) {
    if (!attached) {
      _watching = false;
      return;
    }
    if (_changed) {
      _changed = false;
      _quiet = 0;
    } else {
      _quiet++;
    }
    if (_quiet < SigStill.quietFrames) {
      SchedulerBinding.instance.addPostFrameCallback(_frameDone);
      SchedulerBinding.instance.scheduleFrame();
      return;
    }
    _watching = false;
    _settling = true;
    markNeedsPaint();
    _settling = false;
  }

  ui.Image? _snapshot() {
    if (_hasOwnBoundary(child)) return null;
    final layer = OffsetLayer();
    final context = PaintingContext(layer, Offset.zero & size);
    super.paint(context, Offset.zero);
    // As in the framework's SnapshotWidget: finish the recording to turn
    // the detached layer into an image.
    // ignore: invalid_use_of_protected_member
    context.stopRecordingIfNeeded();
    if (!layer.supportsRasterization()) {
      layer.dispose();
      return null;
    }
    final image = layer.toImageSync(
      Offset.zero & size,
      pixelRatio: _pixelRatio,
    );
    layer.dispose();
    return image;
  }

  static bool _hasOwnBoundary(RenderObject? node) {
    if (node == null) return false;
    if (node.isRepaintBoundary) return true;
    var found = false;
    node.visitChildren((c) => found = found || _hasOwnBoundary(c));
    return found;
  }

  @override
  void detach() {
    _drop();
    _changed = true;
    super.detach();
  }

  @override
  void dispose() {
    _drop();
    super.dispose();
  }
}
