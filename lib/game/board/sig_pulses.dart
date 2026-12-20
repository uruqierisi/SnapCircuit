import 'dart:math' as math;
import 'dart:ui';

import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/game/board/board_scene.dart';
import 'package:snap_circuit/game/board/sig_layout.dart';
import 'package:snap_circuit/game/board/sig_tile_art.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';

/// One leg a travelling pulse follows across a powered tile: from the port
/// where power arrives to a port that carries it on.
final class SigLeg {
  SigLeg(this.cell, this.points, this.depth, this.channel)
    : _lengths = _cumulative(points);

  final GridPosition cell;
  final List<Offset> points;
  final int depth;
  final int channel;
  final List<double> _lengths;

  double get length => _lengths.last;

  static List<double> _cumulative(List<Offset> pts) {
    final out = <double>[0];
    for (var i = 1; i < pts.length; i++) {
      out.add(out.last + (pts[i] - pts[i - 1]).distance);
    }
    return out;
  }

  /// Point at progress [k] (0…1) along the leg.
  Offset at(double k) {
    final d = k.clamp(0.0, 1.0) * length;
    for (var i = 1; i < points.length; i++) {
      if (d <= _lengths[i] || i == points.length - 1) {
        final seg = _lengths[i] - _lengths[i - 1];
        final t = seg <= 0 ? 0.0 : (d - _lengths[i - 1]) / seg;
        return Offset.lerp(points[i - 1], points[i], t.clamp(0.0, 1.0)) ??
            points[i];
      }
    }
    return points.last;
  }
}

/// Travelling energy pulses. Legs are derived from the engine's analysis
/// only: a pulse enters a tile through a port whose neighbour is one hop
/// nearer a source (or through the source's own anchor) and leaves through
/// ports whose neighbour is one hop further (or into a powered receiver).
/// Where two flows meet with nowhere further to go (the far side of a
/// loop), both pulses run to the middle of the track and meet there
/// (Phase 18D Part 2). Disconnected ports never carry a pulse.
final class SigPulses {
  BoardScene? _scene;
  Rect? _frame;
  List<SigLeg> legs = const [];

  /// Tiles between two pulses on a path.
  static const double spacing = 4.5;

  static double get beat => SigMotion.pulse.inMicroseconds / 1e6;

  /// Recomputes legs when the scene or the layout changed.
  void sync(BoardScene scene, SigLayout l) {
    if (identical(scene, _scene) && _frame == l.frame) return;
    _scene = scene;
    _frame = l.frame;
    legs = build(scene, l);
  }

  static List<SigLeg> build(BoardScene scene, SigLayout l) {
    final a = scene.analysis;
    final board = scene.board;
    final sources = <GridPosition, Set<Direction>>{};
    for (final s in scene.puzzle.sources) {
      (sources[s.anchor.cell] ??= {}).add(s.anchor.side);
    }
    final sinks = <GridPosition, Set<Direction>>{};
    for (final r in scene.puzzle.receivers) {
      if (a.receiverState(r.id) == ReceiverState.powered) {
        (sinks[r.anchor.cell] ??= {}).add(r.anchor.side);
      }
    }
    final out = <SigLeg>[];
    for (final pos in board.positions) {
      final channels = a.channelsAt(pos);
      final depth = a.flowDepthAt(pos);
      if (channels.length != 1 || depth == null) continue;
      final tile = board.tileAt(pos);
      final ins = <Direction>[];
      final outs = <Direction>[];
      for (final d in tile.ports.directions) {
        if (depth == 0 && (sources[pos]?.contains(d) ?? false)) {
          ins.add(d);
          continue;
        }
        if (sinks[pos]?.contains(d) ?? false) {
          outs.add(d);
          continue;
        }
        if (!board.connects(pos, d)) continue;
        final next = a.flowDepthAt(pos.step(d));
        if (next == depth - 1) ins.add(d);
        if (next == depth + 1) outs.add(d);
      }
      final r = l.tileRect(pos);
      if (outs.isEmpty && ins.length > 1) {
        // Two flows meet here (the far side of a loop): each pulse runs
        // in to the middle of the track, where they meet.
        for (final i in ins) {
          final o = ins.firstWhere((d) => d != i);
          out.add(
            SigLeg(
              pos,
              meeting(SigTileArt.route(tile.type, r, i, o)),
              depth,
              channels.first.value,
            ),
          );
        }
        continue;
      }
      for (final i in ins) {
        for (final o in outs) {
          out.add(
            SigLeg(
              pos,
              SigTileArt.route(tile.type, r, i, o),
              depth,
              channels.first.value,
            ),
          );
        }
      }
    }
    return out;
  }

  /// The first half of the [route] (by length): from its start port to
  /// the point where two meeting pulses touch.
  static List<Offset> meeting(List<Offset> route) {
    final full = SigLeg(const GridPosition(0, 0), route, 0, 0);
    final half = full.length / 2;
    final out = <Offset>[route.first];
    var run = 0.0;
    for (var i = 1; i < route.length; i++) {
      final seg = (route[i] - route[i - 1]).distance;
      if (run + seg >= half) {
        out.add(full.at(0.5));
        break;
      }
      run += seg;
      out.add(route[i]);
    }
    return out;
  }

  /// Progress of the pulse on a leg at [depth] at time [now], or null when
  /// no pulse is on that tile.
  static double? progress(int depth, double now, {double speed = 1}) {
    final u = now * speed / beat - depth;
    final s = u - (u / spacing).floorToDouble() * spacing;
    return s <= 1 ? s : null;
  }

  /// Draws a comet on [leg] at progress [k]: a short bright tail and a
  /// white-hot head with a small halo.
  static void comet(
    Canvas c,
    SigLeg leg,
    double k,
    double tile,
    Color energy,
    Color core,
    double alpha,
  ) {
    if (alpha <= 0) return;
    final head = leg.at(k);
    final tail = leg.at(math.max(0, k - 0.32));
    final w = tile * SigGeometry.litBand;
    if ((head - tail).distance > 0.5) {
      c.drawLine(
        tail,
        head,
        Paint()
          ..strokeWidth = w * 0.8
          ..strokeCap = StrokeCap.round
          ..shader = Gradient.linear(tail, head, [
            core.withValues(alpha: 0),
            core.withValues(alpha: 0.95 * alpha),
          ]),
      );
    }
    c
      ..drawCircle(
        head,
        w * 1.3,
        Paint()
          ..shader = Gradient.radial(head, w * 1.3, [
            energy.withValues(alpha: 0.7 * alpha),
            energy.withValues(alpha: 0),
          ]),
      )
      ..drawCircle(
        head,
        w * 0.5,
        Paint()..color = core.withValues(alpha: alpha),
      );
  }
}
