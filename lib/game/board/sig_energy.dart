import 'dart:math' as math;

import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/game/board/board_scene.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';

/// A feedback moment the board reports (sound, haptics) when it happens on
/// screen, not when the engine computes it.
enum SigCue {
  connect,
  junction,
  deviceOn,

  /// The second device one move switches on (Phase 18D): a brighter note.
  deviceChain,

  /// The third and later devices of the same move: the brightest note.
  deviceChainHigh,
  disconnect,
  wrong,
}

/// Light of one tile or device: which channel, when it switched on, when
/// it switched off (if it did).
final class SigFlow {
  const SigFlow(this.channel, this.on, {this.off, this.shorted = false});

  final int channel;
  final double on;
  final double? off;
  final bool shorted;

  SigFlow switchedOff(double at) =>
      SigFlow(channel, on, off: at, shorted: shorted);
}

/// A short spark at a tile junction or a device contact.
final class SigSpark {
  const SigSpark({
    required this.at,
    required this.channel,
    this.cell,
    this.device,
  });

  final double at;
  final int channel;
  final GridPosition? cell;
  final String? device;
}

/// Turns successive engine states into animated light. Energy only ever
/// follows the real [CircuitAnalysis]: a tile lights because the engine
/// powers it, delayed by its flow depth so the front visibly travels from
/// the new connection outward.
final class SigEnergy {
  final Map<GridPosition, SigFlow> _tiles = {};
  final Map<String, SigFlow> _devices = {};
  final List<SigSpark> sparks = [];
  final List<(double, SigCue)> _cues = [];

  /// Channel of the most recent connection (its sound's identity).
  int connectChannel = 0;

  /// Fade-in of one tile, fade-out on disconnection.
  static const double rise = 0.12;
  static const double fall = 0.22;

  /// Discharge sparks when a move breaks a circuit, and their spacing.
  static const int maxDischarges = 3;
  static const double dischargeGap = 0.04;

  /// Least gap between two device notes of one move (seconds).
  static const double chainGap = 0.09;

  /// The note of the [index]th device (0-based) one move switches on.
  static SigCue chainCue(int index) => switch (index) {
    0 => SigCue.deviceOn,
    1 => SigCue.deviceChain,
    _ => SigCue.deviceChainHigh,
  };

  static double get _step => SigMotion.perTile.inMicroseconds / 1e6;
  static double get _sparkLife => SigMotion.spark.inMicroseconds / 1e6;

  /// Records [scene] at time [now]. With [instant] the board appears fully
  /// settled (evidence states, reduced motion).
  void update(BoardScene scene, double now, {bool instant = false}) {
    final a = scene.analysis;
    final fresh = <GridPosition, (int, int, bool)>{};
    var lost = false;
    var discharges = 0;
    for (final pos in scene.board.positions) {
      final channels = a.channelsAt(pos);
      final old = _tiles[pos];
      final live = old != null && old.off == null;
      if (channels.isEmpty) {
        if (live) {
          _tiles[pos] = old.switchedOff(now);
          lost = true;
          // A short discharge where the power drops (a few sparks, a
          // beat apart), while the light falls; input is never held.
          if (!instant && discharges < maxDischarges) {
            sparks.add(
              SigSpark(
                at: now + discharges++ * dischargeGap,
                channel: old.channel,
                cell: pos,
              ),
            );
          }
        }
        continue;
      }
      final ch = channels.first.value;
      final shorted = channels.length > 1;
      if (live && old.channel == ch) {
        if (old.shorted != shorted) {
          _tiles[pos] = SigFlow(ch, old.on, shorted: shorted);
        }
        continue;
      }
      fresh[pos] = (ch, a.flowDepthAt(pos) ?? 0, shorted);
    }
    final newDevices = <String, (int, int)>{};
    for (final r in scene.puzzle.receivers) {
      final powered = a.receiverState(r.id) == ReceiverState.powered;
      final old = _devices[r.id];
      final live = old != null && old.off == null;
      if (powered && !live) {
        newDevices[r.id] = (
          r.channel.value,
          (a.flowDepthAt(r.anchor.cell) ?? 0) + 1,
        );
      } else if (!powered && live) {
        _devices[r.id] = old.switchedOff(now);
      }
    }
    final depths = [
      for (final f in fresh.values) f.$2,
      for (final d in newDevices.values) d.$2,
    ];
    final base = depths.isEmpty ? 0 : depths.reduce(math.min);
    double onset(int depth) => instant ? now - 1 : now + (depth - base) * _step;
    for (final MapEntry(key: pos, value: (ch, depth, shorted))
        in fresh.entries) {
      final at = onset(depth);
      _tiles[pos] = SigFlow(ch, at, shorted: shorted);
      final type = scene.board.tileAt(pos).type;
      if (!instant && (type == TileType.tee || type == TileType.cross)) {
        sparks.add(SigSpark(at: at, channel: ch, cell: pos));
        _cues.add((at, SigCue.junction));
      }
      if (!instant && shorted) _cues.add((at, SigCue.wrong));
    }
    // Devices switch on in flow order; when one move lights several, each
    // later one answers a step higher and a beat apart, never stacked.
    final order = newDevices.entries.toList()
      ..sort((a, b) => a.value.$2.compareTo(b.value.$2));
    var heard = double.negativeInfinity;
    for (final (i, MapEntry(key: id, value: (ch, depth))) in order.indexed) {
      final at = onset(depth);
      _devices[id] = SigFlow(ch, at);
      if (!instant) {
        sparks.add(SigSpark(at: at, channel: ch, device: id));
        final cueAt = math.max(at, heard + chainGap);
        heard = cueAt;
        _cues.add((cueAt, chainCue(i)));
      }
    }
    if (!instant && fresh.isNotEmpty) {
      // The connection speaks for the channel nearest its source.
      final first = fresh.values.reduce((a, b) => a.$2 <= b.$2 ? a : b);
      connectChannel = first.$1;
      _cues.add((now, SigCue.connect));
    }
    if (!instant && lost) _cues.add((now, SigCue.disconnect));
    sparks.removeWhere((s) => now - s.at > _sparkLife);
  }

  /// Seconds until the last scheduled light is fully on.
  double settleIn(double now) {
    var last = now;
    for (final f in [..._tiles.values, ..._devices.values]) {
      if (f.off == null) last = math.max(last, f.on + rise);
    }
    return last - now;
  }

  static double _level(SigFlow? f, double now) {
    if (f == null) return 0;
    final up = ((now - f.on) / rise).clamp(0.0, 1.0);
    final off = f.off;
    if (off == null) return up;
    return up * (1 - ((now - off) / fall).clamp(0.0, 1.0));
  }

  /// Tile light 0…1 and its flow, if any.
  (double, SigFlow?) tile(GridPosition p, double now) {
    final f = _tiles[p];
    return (_level(f, now), f);
  }

  double device(String id, double now) => _level(_devices[id], now);

  /// Seconds since the device at [id] switched on (null while off), for
  /// activation animations (a fan spinning up, a robot waking).
  double? deviceSince(String id, double now) {
    final f = _devices[id];
    if (f == null || f.off != null || now < f.on) return null;
    return now - f.on;
  }

  /// Cues due by [now], removed once returned.
  List<SigCue> due(double now) {
    final out = [
      for (final c in _cues)
        if (c.$1 <= now) c.$2,
    ];
    _cues.removeWhere((c) => c.$1 <= now);
    return out;
  }

  double sparkLife() => _sparkLife;
}
