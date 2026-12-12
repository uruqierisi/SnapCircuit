import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/events.dart';

import 'package:snap_circuit/app/theme/board_style.dart';
import 'package:snap_circuit/app/theme/tokens/dimensions.dart';
import 'package:snap_circuit/game/board/lock_painter.dart';
import 'package:snap_circuit/game/board/power_view.dart';
import 'package:snap_circuit/game/board/tile_effects.dart';
import 'package:snap_circuit/game/board/tile_painter.dart';
import 'package:snap_circuit/game/board/tile_pulses.dart';
import 'package:snap_circuit/game/board/tile_raster.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';

/// Timing knobs of a tile, resolved for reduced motion by the game.
final class TileMotion {
  const TileMotion({
    required this.rotate,
    required this.press,
    required this.powerFade,
    required this.refuse,
  });

  static TileMotion resolve({required bool reduceMotion}) => TileMotion(
    rotate: Motion.resolve(Motion.tileRotate, reduceMotion: reduceMotion),
    press: Motion.resolve(Motion.press, reduceMotion: reduceMotion),
    powerFade: Motion.resolve(Motion.snap, reduceMotion: reduceMotion),
    refuse: Motion.resolve(Motion.standard, reduceMotion: reduceMotion),
  );

  final Duration rotate;
  final Duration press;
  final Duration powerFade;
  final Duration refuse;
}

/// One board tile. The logical [tile] is always current; the visual angle
/// eases towards it, so rapid taps queue as extra quarter turns and never
/// block input (TDD §5).
class TileComponent extends PositionComponent with TapCallbacks {
  TileComponent({
    required this.cell,
    required Tile tile,
    required this.decorIndex,
    required this._style,
    required this._motion,
    required this.onTap,
  }) : _tile = tile,
       _angle = tile.orientation * math.pi / 2,
       _target = tile.orientation * math.pi / 2,
       _from = tile.orientation * math.pi / 2,
       super(anchor: Anchor.center);

  final GridPosition cell;

  /// Index into the theme's decorative tile colours.
  final int decorIndex;
  final void Function(GridPosition cell) onTap;

  Tile _tile;
  BoardStyle _style;
  TileMotion _motion;
  List<Path> _paths = const [];
  double _pathSize = -1;

  double _angle;
  double _from;
  double _target;
  double _rotElapsed = 0;

  TilePower _power = TilePower.off;
  TilePower _shown = TilePower.off;
  double _level = 0;
  double _levelFrom = 0;
  double _levelTo = 0;
  double _levelDelay = 0;
  double _levelElapsed = 1;

  double _pressed = 0;
  double _refuseElapsed = 10;
  double _refuseStrength = 0;
  double _time = 0;
  double _celebrate = 0;
  double _pressScale = 1;
  final TileEffects _effects = TileEffects();
  final TilePulses _pulses = TilePulses();
  Set<Direction> _links = const {};
  final TileRaster _raster = TileRaster();

  Color get decor => _style.tileBodies[decorIndex % _style.tileBodies.length];

  Tile get tile => _tile;
  TilePower get power => _power;

  /// Visual angle in radians (tests check it converges on the logic).
  double get visualAngle => _angle;

  /// Logical angle the visual is easing towards.
  double get targetAngle => _target;

  /// Displayed power, 0 (idle) to 1 (fully powered).
  double get powerLevel => _level;

  bool get isRotating => _rotElapsed < _seconds(_motion.rotate);

  /// Seconds left before the current rotation settles.
  double get rotationRemaining =>
      math.max(0, _seconds(_motion.rotate) - _rotElapsed);

  static double _seconds(Duration d) => d.inMicroseconds / 1e6;

  set style(BoardStyle value) => _style = value;
  set motion(TileMotion value) => _motion = value;

  /// Shows the logical [next] tile. One quarter turn clockwise animates; a
  /// quarter turn back (undo) animates backwards; anything else snaps.
  void showTile(Tile next, {required bool animate}) {
    final previous = _tile;
    _tile = next;
    if (previous == next) return;
    final period = next.type.period;
    final delta = (next.orientation - previous.orientation) % 4;
    final turns = switch (delta) {
      _ when previous.type != next.type || period == 1 => 0,
      1 => 1,
      3 when period == 4 => -1,
      _ => 0,
    };
    if (!animate || turns == 0 || _motion.rotate == Duration.zero) {
      _angle = next.orientation * math.pi / 2;
      _from = _angle;
      _target = _angle;
      _rotElapsed = _seconds(_motion.rotate);
      return;
    }
    _from = _angle;
    _target += turns * math.pi / 2;
    _rotElapsed = 0;
  }

  /// Directions in which this tile now connects (to a neighbour or a
  /// terminal); they flash when a rotation lands.
  void showLinks(Set<Direction> links) => _links = links;

  /// Shows [next] power after [delay] (propagation stagger).
  void showPower(TilePower next, {required Duration delay}) {
    if (next == _power) return;
    _power = next;
    final on = next.isPowered || next.shorted;
    if (on) _shown = next;
    _levelFrom = _level;
    _levelTo = on ? 1 : 0;
    _levelDelay = on ? _seconds(delay) : 0;
    _levelElapsed = 0;
  }

  /// Refusal feedback: a firm shake for a locked tile, a light nudge for a
  /// tile that needs no rotation (cross).
  void refuse({required bool locked}) {
    _refuseElapsed = 0;
    _refuseStrength = locked ? 1 : 0.45;
  }

  /// Win flourish on powered tiles.
  void celebrate() => _celebrate = 1;

  @override
  void onTapDown(TapDownEvent event) => _pressed = 1;

  @override
  void onTapUp(TapUpEvent event) {
    _pressed = 0;
    onTap(cell);
  }

  @override
  void onTapCancel(TapCancelEvent event) => _pressed = 0;

  @override
  void update(double dt) {
    super.update(dt);
    _time += dt;
    _stepRotation(dt);
    _stepPower(dt);
    _effects.update(dt);
    _refuseElapsed += dt;
    if (_celebrate > 0) _celebrate = math.max(0, _celebrate - dt / 0.9);
    final press = _seconds(_motion.press);
    final target = _pressed > 0 ? 0.95 : 1.0;
    final k = press == 0 ? 1.0 : math.min(1.0, dt / press);
    _pressScale += (target - _pressScale) * k;
    scale.setAll(_pressScale * _effects.snapScale);
  }

  void _stepRotation(double dt) {
    final duration = _seconds(_motion.rotate);
    if (_rotElapsed >= duration) {
      _angle = _target;
      return;
    }
    _rotElapsed += dt;
    final t = duration == 0 ? 1.0 : math.min(1.0, _rotElapsed / duration);
    _angle = _from + (_target - _from) * Motion.rotateCurve.transform(t);
    // The quarter turn landed: mechanical snap and connected-port flash.
    if (_rotElapsed >= duration && duration > 0) _effects.land(_links);
  }

  void _stepPower(double dt) {
    if (_levelElapsed >= 1 && _levelDelay <= 0) return;
    if (_levelDelay > 0) {
      _levelDelay -= dt;
      if (_levelDelay <= 0 && _levelTo == 1 && _levelFrom == 0) {
        final channel = _shown.channel;
        if (channel != null && _motion.powerFade > Duration.zero) {
          _effects.sparkAt(_shown.inward, _style.poweredBand(channel));
        }
      }
      return;
    }
    final fade = _seconds(_motion.powerFade);
    _levelElapsed = fade == 0 ? 1 : math.min(1, _levelElapsed + dt / fade);
    _level = _levelFrom + (_levelTo - _levelFrom) * _levelElapsed;
    if (_levelElapsed >= 1 && _levelTo == 0) _shown = TilePower.off;
  }

  @override
  void render(Canvas canvas) {
    final s = size.x;
    if (s <= 0) return;
    if (_pathSize != s) {
      _paths = TilePainter.conduitPaths(_tile.type, s);
      _pathSize = s;
    }
    canvas.save();
    final refuse = _seconds(_motion.refuse);
    if (_refuseElapsed < refuse) {
      final t = _refuseElapsed / refuse;
      final dx = math.sin(t * math.pi * 6) * (1 - t) * s * 0.05;
      canvas.translate(dx * _refuseStrength, 0);
    }
    final shorted = _shown.shorted;
    final flicker = shorted ? 0.55 + 0.45 * math.sin(_time * 22).abs() : 1.0;
    final level = _level * flicker;
    final atRest =
        !isRotating &&
        !shorted &&
        _refuseElapsed >= refuse &&
        _celebrate == 0 &&
        (_level == 0 || _level == 1);
    if (atRest) {
      _raster.draw(canvas, s, _pixelRatio, (
        _style,
        decorIndex,
        _tile,
        _target,
        _shown.channel,
        _level,
      ), (c) => _paintArt(c, s, level));
    } else {
      _paintArt(canvas, s, level);
    }
    if (_tile.type != TileType.empty && !isRotating && !shorted) {
      canvas
        ..save()
        ..translate(s / 2, s / 2)
        ..rotate(_angle)
        ..translate(-s / 2, -s / 2);
      _paintPulses(canvas, s, level);
      canvas.restore();
    }
    _effects.paint(canvas, s, style: _style, shorted: shorted, time: _time);
    canvas.restore();
  }

  /// Body, marker, conduits and lock at the current angle and [level].
  void _paintArt(Canvas canvas, double s, double level) {
    final empty = _tile.type == TileType.empty;
    TilePainter.paintBody(
      canvas,
      s,
      style: _style,
      decor: decor,
      locked: _tile.locked,
      empty: empty,
    );
    if (empty) return;
    final channel = _shown.channel;
    final shorted = _shown.shorted;
    TilePainter.paintMarker(
      canvas,
      s,
      style: _style,
      decor: decor,
      channel: channel,
      shorted: shorted,
      level: level,
    );
    canvas
      ..save()
      ..translate(s / 2, s / 2)
      ..rotate(_angle)
      ..translate(-s / 2, -s / 2);
    TilePainter.paintConduit(
      canvas,
      s,
      _paths,
      type: _tile.type,
      style: _style,
      channel: channel,
      shorted: shorted,
      level: level,
      glow: _celebrate,
    );
    canvas.restore();
    if (_tile.locked) {
      final refuse = _seconds(_motion.refuse);
      final nudge = _refuseElapsed < refuse
          ? math.sin(math.pi * _refuseElapsed / refuse)
          : 0.0;
      LockPainter.paint(canvas, s, _style, nudge: nudge);
    }
  }

  /// Physical pixels per logical pixel, for crisp cached art.
  double get _pixelRatio =>
      PlatformDispatcher.instance.implicitView?.devicePixelRatio ?? 1;

  @override
  void onRemove() {
    _raster.dispose();
    super.onRemove();
  }

  void _paintPulses(Canvas canvas, double s, double level) {
    _pulses.paint(
      canvas,
      s,
      type: _tile.type,
      style: _style,
      outward: _shown.outward,
      inward: _shown.inward,
      quarter: (_target / (math.pi / 2)).round() % 4,
      phase: (_time / _pulsePeriod) % 1,
      level: level,
    );
  }

  /// Seconds for an energy bead to cross one tile.
  static const double _pulsePeriod = 0.7;
}
