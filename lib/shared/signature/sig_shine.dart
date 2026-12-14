import 'dart:async';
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
  /// Only the sweep animates; the rest of the loop is a timer, so an
  /// idle screen does not repaint.
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: SigMotion.shine * _Glint.sweep,
  )..addStatusListener(_onStatus);
  Timer? _gap;
  bool _running = false;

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
    if (_on && !_running) {
      _running = true;
      _gap = Timer(SigMotion.shine * (1 - _Glint.sweep), _sweep);
    } else if (!_on && _running) {
      _running = false;
      _gap?.cancel();
      _c
        ..stop()
        ..value = 0;
    }
  }

  void _sweep() {
    if (mounted && _running) unawaited(_c.forward(from: 0));
  }

  void _onStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || !_running) return;
    _c.value = 0;
    _gap = Timer(SigMotion.shine * (1 - _Glint.sweep), _sweep);
  }

  @override
  void dispose() {
    _gap?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      widget.child,
      Positioned.fill(
        child: IgnorePointer(
          child: RepaintBoundary(
            child: CustomPaint(
              painter: _Glint(_c, widget.glint, widget.radius),
            ),
          ),
        ),
      ),
    ],
  );
}

class _Glint extends CustomPainter {
  _Glint(this.k, this.white, this.radius) : super(repaint: k);

  final Animation<double> k;
  final Color white;
  final double radius;

  /// Share of the loop spent sweeping.
  static const double sweep = 0.25;

  @override
  void paint(Canvas canvas, Size size) {
    final t = k.value;
    if (t <= 0 || t >= 1) return;
    final band = size.height * 0.9;
    final x = -band + (size.width + band * 2) * Curves.easeInOut.transform(t);
    final strength = math.sin(math.pi * t);
    // Clip only while a glint is drawn: an idle frame records nothing.
    canvas
      ..save()
      ..clipRRect(
        RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)),
      )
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
