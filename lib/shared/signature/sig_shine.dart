import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';

/// A glint that sweeps across [child] once per [SigMotion.shine] loop,
/// so the main action feels alive without flashing. The sweep covers the
/// first quarter of the loop; the rest is still. Off when [enabled] is
/// false or motion is reduced.
class SigShine extends StatefulWidget {
  const SigShine({
    required this.glint,
    required this.child,
    this.enabled = true,
    this.radius = SigRadii.button,
    super.key,
  });

  /// The glint colour (the palette's core white).
  final Color glint;
  final Widget child;
  final bool enabled;
  final double radius;

  @override
  State<SigShine> createState() => _SigShineState();
}

class _SigShineState extends State<SigShine>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: SigMotion.shine,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(SigShine old) {
    super.didUpdateWidget(old);
    _sync();
  }

  bool get _on => widget.enabled && !MediaQuery.disableAnimationsOf(context);

  void _sync() {
    if (_on && !_c.isAnimating) {
      _c.repeat();
    } else if (!_on && _c.isAnimating) {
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
  Widget build(BuildContext context) => Stack(
    children: [
      widget.child,
      Positioned.fill(
        child: IgnorePointer(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(widget.radius),
            child: CustomPaint(painter: _Glint(_c, widget.glint)),
          ),
        ),
      ),
    ],
  );
}

class _Glint extends CustomPainter {
  _Glint(this.k, this.white) : super(repaint: k);

  final Animation<double> k;
  final Color white;

  /// Share of the loop spent sweeping.
  static const double sweep = 0.25;

  @override
  void paint(Canvas canvas, Size size) {
    final t = k.value / sweep;
    if (t <= 0 || t >= 1) return;
    final band = size.height * 0.9;
    final x = -band + (size.width + band * 2) * Curves.easeInOut.transform(t);
    final strength = math.sin(math.pi * t);
    canvas
      ..save()
      ..translate(x, 0)
      ..skew(-0.5, 0);
    canvas.drawRect(
      Rect.fromLTWH(0, 0, band * 0.55, size.height),
      Paint()
        ..shader = LinearGradient(
          colors: [
            white.withValues(alpha: 0),
            white.withValues(alpha: 0.32 * strength),
            white.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromLTWH(0, 0, band * 0.55, size.height)),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Glint old) => false;
}
