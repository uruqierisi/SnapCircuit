import 'dart:math' as math;
import 'dart:ui';

import 'package:snap_circuit/app/theme/board_style.dart';
import 'package:snap_circuit/game/board/channel_symbol.dart';
import 'package:snap_circuit/game/board/tile_painter.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';

/// What a terminal is: a power source or a receiver device.
sealed class TerminalArt {
  const TerminalArt();
}

final class SourceArt extends TerminalArt {
  const SourceArt();
}

final class DeviceArt extends TerminalArt {
  const DeviceArt(this.kind);
  final DeviceKind kind;
}

/// Original procedural terminal artwork on a 48-unit grid (DESIGN_SYSTEM §8).
/// [level] blends unpowered (0) to activated (1); [time] drives the
/// device-specific animation (lamp glow, fan spin, robot eyes, battery
/// charge).
abstract final class DevicePainter {
  static const double grid = 48;

  /// Paints [art] centred in a square of side [size] at the origin.
  static void paint(
    Canvas canvas,
    double size,
    TerminalArt art, {
    required BoardStyle style,
    required int channel,
    required double level,
    required double time,
    bool showBadge = true,
  }) {
    canvas
      ..save()
      ..scale(size / grid);
    final accent = style.channel(channel);
    _shadow(canvas, style);
    switch (art) {
      case SourceArt():
        _source(canvas, style, accent, level, time);
      case DeviceArt(kind: DeviceKind.lamp):
        _lamp(canvas, style, accent, level, time);
      case DeviceArt(kind: DeviceKind.fan):
        _fan(canvas, style, accent, level, time);
      case DeviceArt(kind: DeviceKind.robot):
        _robot(canvas, style, accent, level, time);
      case DeviceArt(kind: DeviceKind.battery):
        _battery(canvas, style, accent, level, time);
    }
    if (showBadge) _badge(canvas, style, channel, accent);
    canvas.restore();
  }

  static Paint _fill(Color c) => Paint()..color = c;

  static Color _mix(Color a, Color b, double t) => Color.lerp(a, b, t) ?? b;

  static Paint _line(Color c, double w) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..color = c;

  static void _shadow(Canvas canvas, BoardStyle style) {
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(24, 45), width: 34, height: 5),
      _fill(style.well.withValues(alpha: style.isDark ? 0.55 : 0.22)),
    );
  }

  /// Channel symbol badge, top left, for colour-independent identity.
  static void _badge(Canvas canvas, BoardStyle style, int ch, Color accent) {
    final path = ChannelSymbol.forChannel(ch).path(const Offset(6, 7), 4.6);
    canvas
      ..drawPath(path, _fill(accent))
      ..drawPath(
        path,
        _line(style.isDark ? style.well : style.conduitCore, 1.4),
      );
  }

  static void _source(
    Canvas canvas,
    BoardStyle style,
    Color accent,
    double level,
    double time,
  ) {
    const housing = Rect.fromLTWH(7, 5, 34, 36);
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(
          housing.shift(const Offset(0, 3)),
          const Radius.circular(8),
        ),
        _fill(style.terminalDeep),
      )
      ..drawRRect(
        RRect.fromRectAndRadius(housing, const Radius.circular(8)),
        Paint()
          ..shader = Gradient.linear(housing.topCenter, housing.bottomCenter, [
            TilePainter.shade(style.terminalBody, 0.08),
            style.terminalBody,
          ]),
      );
    const face = Rect.fromLTWH(12, 10, 24, 26);
    canvas.drawRRect(
      RRect.fromRectAndRadius(face, const Radius.circular(5)),
      _fill(style.isDark ? style.well : style.conduitCore),
    );
    final bolt = Path()
      ..moveTo(26.5, 12.5)
      ..lineTo(17, 24.5)
      ..lineTo(23, 24.5)
      ..lineTo(21, 33.5)
      ..lineTo(31, 21)
      ..lineTo(25, 21)
      ..close();
    final pulse = 0.5 + 0.5 * math.sin(time * 4);
    if (level > 0) {
      canvas.drawPath(
        bolt,
        _line(accent.withValues(alpha: 0.35 * level * (0.6 + 0.4 * pulse)), 5),
      );
    }
    canvas
      ..drawPath(bolt, _fill(accent))
      ..drawPath(
        bolt,
        _line(
          style.isDark ? style.conduitCore : style.conduitBand,
          style.isDark ? 1.1 : 1.4,
        ),
      );
  }

  static void _lamp(
    Canvas canvas,
    BoardStyle style,
    Color accent,
    double level,
    double time,
  ) {
    const center = Offset(24, 19);
    if (level > 0) {
      final flicker = 0.92 + 0.08 * math.sin(time * 9);
      canvas.drawCircle(
        center,
        19 * flicker,
        Paint()
          ..shader = Gradient.radial(center, 19, [
            style.channelColors[4].withValues(alpha: 0.55 * level),
            style.channelColors[4].withValues(alpha: 0),
          ]),
      );
      final ray = _line(style.channelColors[4].withValues(alpha: level), 2);
      for (var i = 0; i < 5; i++) {
        final a = math.pi * (1.1 + i * 0.2);
        canvas.drawLine(
          center + Offset(math.cos(a) * 15, math.sin(a) * 15),
          center + Offset(math.cos(a) * 19, math.sin(a) * 19),
          ray,
        );
      }
    }
    final glass = _mix(style.deviceGlass, style.channelColors[4], level * 0.85);
    canvas
      ..drawCircle(center, 12.5, _fill(glass))
      ..drawCircle(
        center,
        12.5,
        _line(style.deviceMetalDeep.withValues(alpha: 0.55), 1.4),
      )
      ..drawCircle(
        center.translate(-4.5, -4.5),
        3,
        _fill(style.conduitCore.withValues(alpha: 0.7)),
      );
    final filament = Path()
      ..moveTo(20, 24)
      ..lineTo(20, 18)
      ..lineTo(22.5, 21)
      ..lineTo(25.5, 17)
      ..lineTo(28, 21)
      ..lineTo(28, 24);
    canvas.drawPath(
      filament,
      _line(_mix(style.deviceMetalDeep, style.conduitBand, level), 1.6),
    );
    for (var i = 0; i < 3; i++) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(18, 31.5 + i * 3.6, 12, 3),
          const Radius.circular(1.5),
        ),
        _fill(i.isEven ? style.deviceMetalDeep : style.deviceMetal),
      );
    }
  }

  static void _fan(
    Canvas canvas,
    BoardStyle style,
    Color accent,
    double level,
    double time,
  ) {
    const c = Offset(24, 21);
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(16, 36, 16, 6),
          const Radius.circular(3),
        ),
        _fill(style.deviceMetalDeep),
      )
      ..drawCircle(c, 17, _fill(style.deviceMetalDeep))
      ..drawCircle(
        c,
        14.5,
        _fill(_mix(style.deviceGlass, accent, 0.18 * level)),
      );
    final blade = _mix(style.deviceMetal, accent, level);
    final angle = time * 14 * level;
    for (var i = 0; i < 4; i++) {
      canvas
        ..save()
        ..translate(c.dx, c.dy)
        ..rotate(angle + i * math.pi / 2);
      final path = Path()
        ..moveTo(0, 0)
        ..quadraticBezierTo(9, -3, 11, 3)
        ..quadraticBezierTo(5, 5, 0, 0);
      canvas
        ..drawPath(path, _fill(blade))
        ..restore();
    }
    canvas
      ..drawCircle(c, 3.6, _fill(style.conduitCore))
      ..drawCircle(c, 3.6, _line(style.deviceMetalDeep, 1.2));
  }

  static void _robot(
    Canvas canvas,
    BoardStyle style,
    Color accent,
    double level,
    double time,
  ) {
    final blink = level > 0 && (time % 3.2) < 0.12 ? 0.2 : 1.0;
    canvas
      ..drawLine(
        const Offset(24, 5),
        const Offset(24, 11),
        _line(style.deviceMetalDeep, 2),
      )
      ..drawCircle(
        const Offset(24, 5),
        2.8,
        _fill(_mix(style.deviceMetal, accent, level)),
      );
    const head = Rect.fromLTWH(10, 11, 28, 22);
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(
          head.shift(const Offset(0, 2)),
          const Radius.circular(7),
        ),
        _fill(style.deviceMetalDeep),
      )
      ..drawRRect(
        RRect.fromRectAndRadius(head, const Radius.circular(7)),
        _fill(style.deviceMetal),
      )
      ..drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(14, 15, 20, 13),
          const Radius.circular(5),
        ),
        _fill(style.isDark ? style.well : style.conduitBand),
      );
    final eye = _mix(style.deviceMetalDeep, accent, level);
    for (final x in [19.5, 28.5]) {
      if (level > 0) {
        canvas.drawCircle(
          Offset(x, 21.5),
          4.2,
          _fill(accent.withValues(alpha: 0.3 * level)),
        );
      }
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(x, 21.5),
            width: 4.4,
            height: 5 * blink,
          ),
          const Radius.circular(2),
        ),
        _fill(eye),
      );
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(15, 34, 18, 8),
        const Radius.circular(3),
      ),
      _fill(style.deviceMetalDeep),
    );
  }

  static void _battery(
    Canvas canvas,
    BoardStyle style,
    Color accent,
    double level,
    double time,
  ) {
    const body = Rect.fromLTWH(12, 8, 24, 34);
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(19, 4, 10, 5),
          const Radius.circular(2),
        ),
        _fill(style.deviceMetalDeep),
      )
      ..drawRRect(
        RRect.fromRectAndRadius(
          body.shift(const Offset(0, 2)),
          const Radius.circular(6),
        ),
        _fill(style.deviceMetalDeep),
      )
      ..drawRRect(
        RRect.fromRectAndRadius(body, const Radius.circular(6)),
        _fill(style.deviceMetal),
      )
      ..drawRRect(
        RRect.fromRectAndRadius(body.deflate(3.5), const Radius.circular(4)),
        _fill(style.isDark ? style.well : style.conduitBand),
      );
    // Cells fill bottom-up while powered, then hold full.
    final charge = level <= 0
        ? 0.0
        : math.min(1.0, (time % 2.4) / 1.6 + level * 0.34);
    for (var i = 0; i < 3; i++) {
      final lit = level > 0 && charge >= (i + 1) / 3 - 0.01;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(17, 31.5 - i * 8.5, 14, 6.5),
          const Radius.circular(2),
        ),
        _fill(
          lit
              ? accent.withValues(alpha: level)
              : style.deviceMetalDeep.withValues(alpha: 0.6),
        ),
      );
    }
  }
}
