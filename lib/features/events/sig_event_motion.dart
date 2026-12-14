import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';

/// Event card motion (Phase 17.7): a ready crate bobs and glows so it
/// reads as "tap me", and charge flows along the progress bar. Both hold
/// still under reduced motion.
class SigEventPulse extends StatefulWidget {
  const SigEventPulse({required this.builder, this.enabled = true, super.key});

  /// Builds with the loop phase 0…1 (always 0 when still).
  final Widget Function(BuildContext context, double t) builder;
  final bool enabled;

  /// One loop.
  static const Duration loop = Duration(milliseconds: 1600);

  @override
  State<SigEventPulse> createState() => _SigEventPulseState();
}

class _SigEventPulseState extends State<SigEventPulse>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: SigEventPulse.loop,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(SigEventPulse old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    final on = widget.enabled && !MediaQuery.disableAnimationsOf(context);
    if (on && !_c.isAnimating) {
      _c.repeat();
    } else if (!on && _c.isAnimating) {
      _c
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: AnimatedBuilder(
      animation: _c,
      builder: (context, _) => widget.builder(context, _c.value),
    ),
  );
}

/// Bob offset (pixels) and glow strength 0…1 of a ready crate at [t].
({double dy, double glow}) crateBob(double t) {
  final s = math.sin(2 * math.pi * t);
  return (dy: -3 * (0.5 + 0.5 * s), glow: 0.5 + 0.5 * s);
}

/// A soft bright band travelling along a filled progress bar.
class SigBarShimmer extends CustomPainter {
  SigBarShimmer(this.p, this.t, this.fill);

  final SignaturePalette p;
  final double t;

  /// Filled share 0…1; the band stays inside it.
  final double fill;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width * fill.clamp(0.0, 1.0);
    if (w <= 0 || t <= 0) return;
    final band = math.min(w, size.height * 6);
    final x = -band + (w + band) * t;
    final rect = Rect.fromLTWH(x, 0, band, size.height);
    canvas
      ..save()
      ..clipRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(0, 0, w, size.height),
          Radius.circular(size.height / 2),
        ),
      )
      ..drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(
            colors: [
              p.core.withValues(alpha: 0),
              p.core.withValues(alpha: 0.55),
              p.core.withValues(alpha: 0),
            ],
          ).createShader(rect),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(SigBarShimmer old) =>
      old.t != t || old.fill != fill || old.p != p;
}
