import 'dart:ui' show PathMetric;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:snap_circuit/app/theme/concepts/lab_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/features/menu/lab/lab_backdrop.dart';
import 'package:snap_circuit/features/menu/lab/lab_layout.dart';
import 'package:snap_circuit/features/menu/lab/lab_machines.dart';
import 'package:snap_circuit/features/menu/lab/lab_reactor.dart';
import 'package:snap_circuit/features/menu/lab/lab_robots.dart';

/// The Home hub's illustrated power laboratory (owner update, D-060).
///
/// Two layers: a still backdrop (hall, city window, floor, cabinets with
/// the player's devices), cached by a repaint boundary and repainted only
/// when the theme or progress changes; and an animated layer (reactor,
/// current in the conduits, machines, robots, sparks) driven by one ticker
/// that repaints only that layer. Reduced motion holds a single frame.
/// Hidden routes pause the ticker ([TickerMode]).
class SigLabScene extends StatefulWidget {
  const SigLabScene({
    required this.palette,
    required this.progress,
    required this.sectorLit,
    this.still = false,
    super.key,
  });

  final SignaturePalette palette;
  final LabProgress progress;

  /// Completed levels of the current sector (the reactor's base lamps).
  final int sectorLit;
  final bool still;

  /// The frame shown when motion is reduced.
  static const double stillTime = 1.3;

  @override
  State<SigLabScene> createState() => _SigLabSceneState();
}

class _SigLabSceneState extends State<SigLabScene>
    with SingleTickerProviderStateMixin {
  final ValueNotifier<double> _time = ValueNotifier(SigLabScene.stillTime);
  late final Ticker _ticker = createTicker(
    (e) => _time.value = SigLabScene.stillTime + e.inMicroseconds / 1e6,
  );

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(SigLabScene old) {
    super.didUpdateWidget(old);
    if (old.still != widget.still) _sync();
  }

  void _sync() {
    if (widget.still) {
      _ticker.stop();
      _time.value = SigLabScene.stillTime;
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
    final sig = widget.palette;
    final lab = LabPalette.of(dark: sig.dark);
    return ExcludeSemantics(
      child: Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(
            child: CustomPaint(
              painter: LabBackdropPainter(
                lab: lab,
                sig: sig,
                progress: widget.progress,
              ),
            ),
          ),
          RepaintBoundary(
            child: CustomPaint(
              painter: LabLivePainter(
                lab: lab,
                progress: widget.progress,
                sectorLit: widget.sectorLit,
                time: _time,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The animated layer of the lab.
class LabLivePainter extends CustomPainter {
  LabLivePainter({
    required this.lab,
    required this.progress,
    required this.sectorLit,
    required this.time,
  }) : super(repaint: time);

  final LabPalette lab;
  final LabProgress progress;
  final int sectorLit;
  final ValueListenable<double> time;

  Size? _measuredFor;
  List<PathMetric> _metrics = const [];

  List<PathMetric> _measure(LabLayout l) {
    if (_measuredFor != l.size) {
      _measuredFor = l.size;
      _metrics = [for (final path in l.conduits) ...path.computeMetrics()];
    }
    return _metrics;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final l = LabLayout(size);
    final t = time.value;
    final power = 0.45 + 0.55 * progress.charge;
    LabMachines.conduits(canvas, l, lab, _measure(l), power, t);
    LabMachines.generator(canvas, l, lab, power, t);
    LabMachines.batteries(canvas, l, lab, t);
    LabReactor.paint(canvas, l, lab, progress, sectorLit, t);
    LabMachines.sparks(canvas, l, lab, power, t);
    LabRobots.paint(canvas, l, lab, t);
  }

  @override
  bool shouldRepaint(LabLivePainter old) =>
      old.lab != lab ||
      old.progress != progress ||
      old.sectorLit != sectorLit ||
      old.time != time;
}
