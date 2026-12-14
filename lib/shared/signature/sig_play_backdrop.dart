import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/shared/signature/sig_layers.dart';

/// The gameplay backdrop (Phase 17.3): the calm circuit backdrop with a
/// soft energy glow behind the board, and one cheap animated layer where
/// current runs along the traces and a few motes drift upward. Under
/// reduced motion ([still]) it holds a single frame. Hidden routes pause
/// the ticker ([TickerMode]).
class SigPlayBackdrop extends StatefulWidget {
  const SigPlayBackdrop({required this.palette, this.still = false, super.key});

  final SignaturePalette palette;
  final bool still;

  @override
  State<SigPlayBackdrop> createState() => _SigPlayBackdropState();
}

class _SigPlayBackdropState extends State<SigPlayBackdrop>
    with SingleTickerProviderStateMixin {
  final ValueNotifier<double> _time = ValueNotifier(0);
  late final Ticker _ticker = createTicker(
    (e) => _time.value = e.inMicroseconds / 1e6,
  );

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(SigPlayBackdrop old) {
    super.didUpdateWidget(old);
    if (old.still != widget.still) _sync();
  }

  void _sync() {
    if (widget.still) {
      _ticker.stop();
      _time.value = 0;
    } else if (!_ticker.isActive) {
      _ticker.start();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    return Stack(
      fit: StackFit.expand,
      children: [
        SigBackdrop(palette: p),
        RepaintBoundary(child: CustomPaint(painter: _Glow(p))),
        if (!widget.still)
          RepaintBoundary(child: CustomPaint(painter: _Live(p, _time))),
      ],
    );
  }
}

/// A soft energy-tinted glow where the board sits.
class _Glow extends CustomPainter {
  _Glow(this.p);

  final SignaturePalette p;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = Offset(size.width / 2, size.height * 0.5);
    final r = size.width * 0.85;
    canvas.drawCircle(
      centre,
      r,
      Paint()
        ..shader = RadialGradient(
          colors: [
            p.energyOf(0).withValues(alpha: p.dark ? 0.16 : 0.09),
            p.energyOf(0).withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: centre, radius: r)),
    );
  }

  @override
  bool shouldRepaint(_Glow old) => old.p != p;
}

/// Current pulses along the backdrop traces and rising motes.
class _Live extends CustomPainter {
  _Live(this.p, this.time) : super(repaint: time);

  final SignaturePalette p;
  final ValueListenable<double> time;

  /// Seconds for one pulse to run a trace, and between two runs.
  static const double run = 1.6;
  static const double every = 5.5;
  static const int motes = 14;

  @override
  void paint(Canvas canvas, Size size) {
    final t = time.value;
    final energy = p.energyOf(0);
    final traces = SigBackdrop.traces(size);
    for (final (i, trace) in traces.indexed) {
      final phase = (t + i * 1.37) % every;
      if (phase > run) continue;
      final k = phase / run;
      _pulse(canvas, trace, k, energy);
    }
    final mote = Paint();
    for (var i = 0; i < motes; i++) {
      final speed = 9.0 + (i * 13) % 11;
      final x = size.width * ((i * 0.618) % 1) + math.sin(t * 0.6 + i) * 10;
      final y = size.height - ((t * speed + i * 97) % (size.height * 0.6));
      final fade = ((size.height - y) / (size.height * 0.6)).clamp(0.0, 1.0);
      mote.color = energy.withValues(
        alpha: (p.dark ? 0.5 : 0.35) * math.sin(math.pi * fade),
      );
      canvas.drawCircle(Offset(x, y), 1.6 + (i % 3) * 0.7, mote);
    }
  }

  static void _pulse(Canvas c, List<Offset> trace, double k, Color energy) {
    final [a, b, end] = trace;
    final first = (b - a).distance;
    final total = first + (end - b).distance;
    final d = total * k;
    final at = d <= first
        ? Offset.lerp(a, b, d / first) ?? a
        : Offset.lerp(b, end, (d - first) / (total - first)) ?? end;
    final fade = math.sin(math.pi * k);
    c
      ..drawCircle(
        at,
        9,
        Paint()
          ..shader = RadialGradient(
            colors: [
              energy.withValues(alpha: 0.55 * fade),
              energy.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromCircle(center: at, radius: 9)),
      )
      ..drawCircle(at, 2.2, Paint()..color = energy.withValues(alpha: fade));
  }

  @override
  bool shouldRepaint(_Live old) => old.p != p || old.time != time;
}
