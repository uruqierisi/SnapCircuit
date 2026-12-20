import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/app/art/graded_image.dart';
import 'package:snap_circuit/app/theme/art_tones.dart';
import 'package:snap_circuit/features/menu/island/island_layout.dart';

/// The moving parts of the Home island (Phase 18.11): the wind turbine's
/// rotor turns, a glint sweeps the solar array, the buildings' indicator
/// lights blink and breathe, and the two waterfalls flow. Everything is
/// driven by the scene's clock ([time], seconds), so reduced motion (a
/// stopped clock) leaves a still frame. Only buildings the player has
/// earned are animated.
class IslandLife extends StatelessWidget {
  const IslandLife({
    required this.built,
    required this.size,
    required this.time,
    required this.night,
    super.key,
  });

  final List<IslandProp> built;

  /// Side of the square island image.
  final double size;
  final ValueNotifier<double> time;
  final bool night;

  /// Where a building's image sits on the island (same as the static
  /// layer draws it).
  static Rect propRect(IslandProp prop, double size) {
    final w = size * IslandSpots.propWidth;
    return Rect.fromLTWH(
      prop.pad.centre.dx * size - w / 2,
      prop.pad.centre.dy * size - w * 0.78,
      w,
      w,
    );
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: RepaintBoundary(
            child: CustomPaint(
              painter: _LifePainter(built: built, time: time, night: night),
            ),
          ),
        ),
        for (final prop in built)
          if (prop == IslandProp.turbine)
            Positioned.fromRect(
              rect: propRect(prop, size),
              child: RepaintBoundary(
                child: _Rotor(time: time, night: night),
              ),
            ),
      ],
    ),
  );
}

/// The turbine rotor, turned by [IslandRotorMath].
class _Rotor extends StatelessWidget {
  const _Rotor({required this.time, required this.night});

  final ValueNotifier<double> time;
  final bool night;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final side = box.maxWidth;
      final rotor = ResizeImage(
        const AssetImage(ArtAssets.propRotor),
        width: (side * 2).round(),
      );
      final image = Image(
        image: night ? GradedImage(rotor, ArtTones.night) : rotor,
        gaplessPlayback: true,
      );
      return ValueListenableBuilder<double>(
        valueListenable: time,
        builder: (context, t, child) => Transform(
          transform: IslandRotorMath.turn(t * IslandRotorMath.speed, side),
          child: child,
        ),
        child: image,
      );
    },
  );
}

/// Indicator lights, the solar glint and the waterfalls.
class _LifePainter extends CustomPainter {
  _LifePainter({required this.built, required this.time, required this.night})
    : super(repaint: time);

  final List<IslandProp> built;
  final ValueNotifier<double> time;
  final bool night;

  /// At night the island's lights are drawn in the night grade, as the
  /// graded layer they used to sit under drew them (Phase 18D Part 2).
  Color _tone(Color colour) =>
      night ? ArtTones.grade(colour, ArtTones.night) : colour;

  @override
  void paint(Canvas canvas, Size size) {
    final t = time.value;
    final w = size.width;
    _falls(canvas, w, t);
    for (final prop in built) {
      final rect = IslandLife.propRect(prop, w);
      Offset at(Offset f) => rect.topLeft + Offset(f.dx, f.dy) * rect.width;
      final r = rect.width;
      switch (prop) {
        case IslandProp.solar:
          _glint(canvas, rect, t);
        case IslandProp.turbine:
          break;
        case IslandProp.lab:
          _blink(canvas, at(const Offset(0.48, 0.05)), r * 0.05, t, 1.6, 0);
          for (final (i, f) in const [
            Offset(0.37, 0.63),
            Offset(0.60, 0.63),
          ].indexed) {
            _glow(
              canvas,
              at(f),
              r * 0.07,
              _tone(ArtTones.lamp),
              (night ? 0.55 : 0.25) + 0.15 * math.sin(t * 1.3 + i * 2),
            );
          }
        case IslandProp.dish:
          _blink(canvas, at(const Offset(0.45, 0.13)), r * 0.045, t, 2.2, 1);
          _blink(canvas, at(const Offset(0.62, 0.71)), r * 0.03, t, 0.9, 2);
        case IslandProp.fusion:
          final breath = 0.5 + 0.5 * math.sin(t * 2 * math.pi / 3.2);
          _glow(
            canvas,
            at(const Offset(0.5, 0.33)),
            r * 0.2,
            _tone(ArtTones.energy),
            0.18 + 0.22 * breath,
          );
          _blink(canvas, at(const Offset(0.59, 0.63)), r * 0.035, t, 1.4, 3);
        case IslandProp.spire:
          _blink(canvas, at(const Offset(0.5, 0.05)), r * 0.05, t, 1.2, 4);
          // A pulse climbs the rings.
          for (final (i, y) in const [0.31, 0.17].indexed) {
            final k = math.max(0, math.sin(t * 3 - i * 1.2));
            _glow(
              canvas,
              at(Offset(0.5, y)),
              r * 0.12,
              _tone(ArtTones.energy),
              0.15 + 0.45 * k,
            );
          }
      }
    }
  }

  void _glow(Canvas c, Offset at, double r, Color colour, double alpha) =>
      c.drawCircle(
        at,
        r,
        Paint()
          ..color = colour.withValues(alpha: alpha.clamp(0.0, 1.0))
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.6),
      );

  /// A light that flashes once per [period] seconds, offset by [seed].
  void _blink(Canvas c, Offset at, double r, double t, double period, int s) {
    final k = ((t / period) + s * 0.37) % 1;
    final on = k < 0.18 ? math.sin(k / 0.18 * math.pi) : 0.0;
    _glow(c, at, r * 1.6, _tone(ArtTones.energy), 0.12 + 0.5 * on);
    c.drawCircle(
      at,
      r * 0.45,
      Paint()
        ..color = _tone(ArtTones.eyeCore).withValues(alpha: 0.35 + 0.65 * on),
    );
  }

  /// Sunlight running across the panels every few seconds.
  void _glint(Canvas c, Rect rect, double t) {
    final k = (t / 5.5) % 1;
    if (k > 0.35) return;
    final x = rect.left + rect.width * (k / 0.35 * 1.4 - 0.2);
    final band = Path()
      ..moveTo(x, rect.top + rect.height * 0.1)
      ..lineTo(x + rect.width * 0.12, rect.top + rect.height * 0.1)
      ..lineTo(x - rect.width * 0.18, rect.top + rect.height * 0.62)
      ..lineTo(x - rect.width * 0.3, rect.top + rect.height * 0.62)
      ..close();
    c.drawPath(
      band,
      Paint()
        ..color = _tone(ArtTones.spark).withValues(alpha: night ? 0.12 : 0.35)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, rect.width * 0.04),
    );
  }

  /// Water streaks run down the two painted falls; mist at their feet.
  void _falls(Canvas c, double w, double t) {
    for (final (i, fall) in IslandSpots.waterfalls.indexed) {
      final top = fall.top * w;
      final bottom = fall.bottom * w;
      final x = fall.center.dx * w;
      final half = fall.width * w / 2;
      final streak = Paint()
        ..color = _tone(ArtTones.eyeCore).withValues(alpha: night ? 0.35 : 0.6)
        ..strokeWidth = math.max(1, half * 0.28)
        ..strokeCap = StrokeCap.round;
      for (var s = 0; s < 5; s++) {
        final k = (t * 0.9 + s / 5 + i * 0.13) % 1;
        final y = top + (bottom - top) * k;
        final dx = (s - 2) * half * 0.42;
        c.drawLine(
          Offset(x + dx, y),
          Offset(x + dx, math.min(bottom, y + (bottom - top) * 0.12)),
          streak,
        );
      }
      final mist = 0.5 + 0.5 * math.sin(t * 2.4 + i);
      _glow(
        c,
        Offset(x, bottom),
        half * 1.6,
        _tone(ArtTones.eyeCore),
        (night ? 0.15 : 0.3) + 0.15 * mist,
      );
    }
  }

  @override
  bool shouldRepaint(_LifePainter old) =>
      old.night != night || old.built != built || old.time != time;
}

/// The turbine rotor's turn in its own (foreshortened) plane: the art's
/// rotor plane maps to the image by [_axes] about [_hub]
/// (`tool/art/split_turbine.py`).
abstract final class IslandRotorMath {
  static const Offset _hub = Offset(0.4622, 0.3125);

  /// Row-major 2×2 map from rotor-plane units to image fractions.
  static const List<double> _axes = [0.3007, 0.0642, -0.0256, 0.2977];

  /// Radians per second: a calm, steady breeze.
  static const double speed = 0.9;

  static Matrix4 turn(double angle, double side) {
    final [a, b, c, d] = _axes;
    final det = a * d - b * c;
    final (ia, ib, ic, id) = (d / det, -b / det, -c / det, a / det);
    final (cs, sn) = (math.cos(angle), math.sin(angle));
    // K = A · R · A⁻¹
    final r00 = a * cs + b * sn;
    final r01 = -a * sn + b * cs;
    final r10 = c * cs + d * sn;
    final r11 = -c * sn + d * cs;
    final k00 = r00 * ia + r01 * ic;
    final k01 = r00 * ib + r01 * id;
    final k10 = r10 * ia + r11 * ic;
    final k11 = r10 * ib + r11 * id;
    final hx = _hub.dx * side;
    final hy = _hub.dy * side;
    return Matrix4(
      k00,
      k10,
      0,
      0, //
      k01,
      k11,
      0,
      0, //
      0,
      0,
      1,
      0, //
      hx - k00 * hx - k01 * hy,
      hy - k10 * hx - k11 * hy,
      0,
      1, //
    );
  }
}
