import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';

import 'package:snap_circuit/app/theme/board_style.dart';
import 'package:snap_circuit/game/board/board_layout.dart';
import 'package:snap_circuit/game/board/device_painter.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';

/// A power source or receiver device outside the board edge, with the
/// connector stub that meets its boundary tile.
class TerminalComponent extends PositionComponent {
  TerminalComponent({
    required this.id,
    required this.art,
    required this.anchorPoint,
    required this.channel,
    required this._style,
    required this._fade,
  }) : super(anchor: Anchor.center);

  final String id;
  final TerminalArt art;
  final TerminalAnchor anchorPoint;
  final int channel;

  BoardStyle _style;
  Duration _fade;
  Offset _edge = Offset.zero;
  double _conduit = 0;

  bool _on = false;
  double _level = 0;
  double _delay = 0;
  double _time = 0;
  double _celebrate = 0;
  bool _wrong = false;
  double _spin = 0;
  double _spinSpeed = 0;

  /// Fan blade speed when fully powered (radians per second).
  static const double _fanSpeed = 14;

  bool get isOn => _on;
  double get powerLevel => _level;

  set style(BoardStyle value) => _style = value;
  set fade(Duration value) => _fade = value;

  /// Places the terminal for [layout].
  void place(BoardLayout layout) {
    final c = layout.terminalCenter(anchorPoint);
    position = Vector2(c.dx, c.dy);
    size = Vector2.all(layout.terminalSize);
    _edge = layout.tileEdgePoint(anchorPoint) - c;
    _conduit = layout.conduitWidth;
  }

  /// Shows the terminal as powered (or attached, for a source).
  void showPowered(bool on, {required Duration delay, bool wrong = false}) {
    _wrong = wrong;
    if (on == _on) return;
    _on = on;
    _delay = on ? delay.inMicroseconds / 1e6 : 0;
  }

  void celebrate() => _celebrate = 1;

  @override
  void update(double dt) {
    super.update(dt);
    _time += dt;
    if (_celebrate > 0) _celebrate = math.max(0, _celebrate - dt / 1.2);
    // The fan spins up and coasts down instead of jumping to speed.
    final targetSpeed = _fanSpeed * _level;
    _spinSpeed += (targetSpeed - _spinSpeed) * math.min(1, dt * 1.6);
    _spin = (_spin + _spinSpeed * dt) % (2 * math.pi);
    if (_delay > 0) {
      _delay -= dt;
      return;
    }
    final fade = _fade.inMicroseconds / 1e6;
    final target = _on ? 1.0 : 0.0;
    _level = fade == 0
        ? target
        : (_level + (target - _level) * math.min(1, dt / fade * 3));
    if ((_level - target).abs() < 0.01) _level = target;
  }

  @override
  void render(Canvas canvas) {
    final s = size.x;
    if (s <= 0) return;
    final centre = Offset(s / 2, s / 2);
    _paintStub(canvas, centre);
    final bounce = 1 + 0.08 * math.sin(_celebrate * math.pi);
    canvas
      ..save()
      ..translate(centre.dx, centre.dy)
      ..scale(bounce)
      ..translate(-s / 2, -s / 2);
    DevicePainter.paint(
      canvas,
      s,
      art,
      style: _style,
      channel: channel,
      pose: DevicePose(
        level: _level,
        time: _time,
        spin: _spin,
        wrong: _wrong,
        celebrate: _celebrate,
      ),
    );
    canvas.restore();
  }

  void _paintStub(Canvas canvas, Offset centre) {
    final end = centre + _edge;
    final dir = _edge.distance == 0 ? Offset.zero : _edge / _edge.distance;
    final start = centre + dir * (size.x * 0.3);
    final w = _conduit * 0.9;
    Paint stroke(double width, Color c) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.butt
      ..color = c;
    final hot = _style.channel(channel);
    if (_level > 0) {
      canvas.drawLine(
        start,
        end,
        stroke(w * 2.1, hot.withValues(alpha: 0.25 * _level)),
      );
    }
    canvas
      ..drawLine(
        start,
        end,
        stroke(w, _style.isDark ? _style.well : _style.conduitBand),
      )
      ..drawLine(
        start,
        end,
        stroke(
          w * 0.55,
          Color.lerp(
                _style.isDark ? _style.deviceMetal : _style.conduitCore,
                hot,
                _level,
              ) ??
              hot,
        ),
      );
  }
}
