import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';

import 'package:snap_circuit/app/theme/board_style.dart';

/// Points at one tile on a tutorial level: a pulsing ring around it and a
/// repeating tap ripple at its centre. It never takes input.
class TutorialGuideComponent extends PositionComponent {
  TutorialGuideComponent({required this._style, required this._animate})
    : super(anchor: Anchor.center, priority: 10);

  BoardStyle _style;
  bool _animate;
  double _time = 0;

  set style(BoardStyle value) => _style = value;
  set animate(bool value) => _animate = value;

  /// Seconds per tap ripple.
  static const double _period = 1.4;

  @override
  void update(double dt) {
    super.update(dt);
    if (_animate) _time += dt;
  }

  @override
  void render(Canvas canvas) {
    final s = size.x;
    if (s <= 0) return;
    final ring = _style.isDark ? _style.poweredCore : _style.conduitBand;
    final accent = _style.channel(0);
    final phase = (_time / _period) % 1;
    final breathe = _animate ? 0.5 + 0.5 * math.sin(_time * 4) : 1.0;
    final rect = Rect.fromLTWH(0, 0, s, s).inflate(s * 0.06);
    final rr = RRect.fromRectAndRadius(rect, Radius.circular(s * 0.16));
    canvas
      ..drawRRect(
        rr,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * 0.09
          ..color = accent.withValues(alpha: 0.25 + 0.2 * breathe),
      )
      ..drawRRect(
        rr,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(2, s * 0.035)
          ..color = ring,
      );
    // Tap ripple off-centre, so it never hides the conductor: a hollow
    // touch ring that presses, then a ring that expands.
    final c = Offset(s * 0.74, s * 0.74);
    final press = _animate ? (phase < 0.25 ? phase / 0.25 : 1.0) : 1.0;
    canvas
      ..drawCircle(
        c,
        s * (0.1 - 0.02 * press),
        Paint()..color = ring.withValues(alpha: 0.35),
      )
      ..drawCircle(
        c,
        s * (0.1 - 0.02 * press),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.5, s * 0.025)
          ..color = ring,
      );
    if (_animate && phase >= 0.25) {
      final t = (phase - 0.25) / 0.75;
      canvas.drawCircle(
        c,
        s * (0.1 + 0.16 * t),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.5, s * 0.03)
          ..color = ring.withValues(alpha: 0.8 * (1 - t)),
      );
    }
  }
}
