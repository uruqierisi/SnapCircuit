import 'dart:math' as math;
import 'dart:ui';

import 'package:snap_circuit/app/theme/board_style.dart';
import 'package:snap_circuit/app/theme/tokens/palette.dart';
import 'package:snap_circuit/game/board/channel_symbol.dart';
import 'package:snap_circuit/game/board/device_parts.dart';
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

/// Everything that animates a terminal, beyond its identity.
final class DevicePose {
  const DevicePose({
    this.level = 0,
    this.time = 0,
    this.spin = 0,
    this.wrong = false,
    this.celebrate = 0,
  });

  /// 0 = inactive, 1 = fully active.
  final double level;

  /// Seconds, for idle and active loops.
  final double time;

  /// Fan blade angle (radians), integrated by the component so the fan
  /// accelerates and slows down smoothly.
  final double spin;

  /// The device is reached only by another channel, or shorted.
  final bool wrong;

  /// Win flourish, 1 → 0.
  final double celebrate;
}

/// Original procedural device illustrations on a 48-unit grid (DESIGN_SYSTEM
/// §8). One industrial-electrical language: machined housings with a
/// contour, a coloured functional part and a riveted channel plate.
abstract final class DevicePainter {
  static const double grid = 48;

  /// Paints [art] centred in a square of side [size] at the origin.
  static void paint(
    Canvas canvas,
    double size,
    TerminalArt art, {
    required BoardStyle style,
    required int channel,
    DevicePose pose = const DevicePose(),
    bool showPlate = true,
  }) {
    canvas
      ..save()
      ..scale(size / grid);
    final p = DeviceParts(style, pose);
    final accent = style.channel(channel);
    p.shadow(canvas);
    if (pose.celebrate > 0) p.celebrateRing(canvas, accent);
    switch (art) {
      case SourceArt():
        _source(canvas, p, accent);
      case DeviceArt(kind: DeviceKind.lamp):
        _lamp(canvas, p);
      case DeviceArt(kind: DeviceKind.fan):
        _fan(canvas, p);
      case DeviceArt(kind: DeviceKind.robot):
        _robot(canvas, p);
      case DeviceArt(kind: DeviceKind.battery):
        _battery(canvas, p);
    }
    if (showPlate) {
      p.channelPlate(canvas, ChannelSymbol.forChannel(channel), accent);
    }
    if (pose.wrong) p.wrongMark(canvas);
    canvas.restore();
  }

  /// Generator: teal housing, rivets and a pulsing energy core in the
  /// channel colour with a bolt.
  static void _source(Canvas canvas, DeviceParts p, Color accent) {
    final s = p.style;
    const housing = Rect.fromLTWH(6, 5, 36, 36);
    p.housing(canvas, housing, 9, s.terminalBody, s.terminalDeep);
    for (final (x, y) in [(11.0, 10.0), (37.0, 10.0), (11.0, 36.0)]) {
      p.rivet(canvas, Offset(x, y));
    }
    const c = Offset(24, 23);
    canvas.drawCircle(c, 12.5, DeviceParts.fill(s.well));
    final pulse = 0.55 + 0.45 * (math.sin(p.pose.time * 3) + 1) / 2;
    final energy = math.max(pulse * 0.7, p.pose.level);
    canvas
      ..drawCircle(
        c,
        11 + 2.5 * energy,
        DeviceParts.fill(accent.withValues(alpha: 0.25 * energy)),
      )
      ..drawCircle(
        c,
        9.5,
        Paint()
          ..shader = Gradient.radial(
            c,
            9.5,
            [
              DeviceParts.mix(accent, Palette.white, 0.55 * energy),
              accent,
              DeviceParts.mix(accent, s.well, 0.35),
            ],
            [0, 0.55, 1],
          ),
      );
    final bolt = Path()
      ..moveTo(26, 15.5)
      ..lineTo(19.5, 24.5)
      ..lineTo(23.5, 24.5)
      ..lineTo(21.5, 31)
      ..lineTo(28.5, 21.5)
      ..lineTo(24.5, 21.5)
      ..close();
    canvas
      ..drawPath(bolt, DeviceParts.fill(Palette.white))
      ..drawPath(bolt, DeviceParts.line(s.well.withValues(alpha: 0.6), 0.8));
  }

  /// Bulb on a screw base; warms from glass to a glowing filament and halo.
  static void _lamp(Canvas canvas, DeviceParts p) {
    final s = p.style;
    final on = p.pose.level;
    const c = Offset(24, 18);
    if (on > 0) {
      final breathe = 0.92 + 0.08 * math.sin(p.pose.time * 4);
      final r = (13 + 7 * on) * breathe;
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = Gradient.radial(c, r, [
            Palette.gold.withValues(alpha: 0.5 * on),
            Palette.gold.withValues(alpha: 0),
          ]),
      );
    }
    final bulb = Path()
      ..addOval(Rect.fromCircle(center: c, radius: 12.5))
      ..moveTo(17, 26)
      ..lineTo(19.5, 31.5)
      ..lineTo(28.5, 31.5)
      ..lineTo(31, 26)
      ..close();
    final warm = DeviceParts.mix(Palette.gold, Palette.white, 0.35);
    final idleGlass = DeviceParts.mix(s.deviceGlass, s.deviceMetal, 0.35);
    canvas.drawPath(
      bulb,
      Paint()
        ..shader = Gradient.radial(
          c,
          14,
          [
            DeviceParts.mix(s.deviceGlass, Palette.white, on),
            DeviceParts.mix(s.deviceGlass, warm, on),
            DeviceParts.mix(idleGlass, Palette.gold, on),
          ],
          [0, 0.5, 1],
        ),
    );
    p.outline(canvas, bulb);
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: 8.5),
      math.pi * 1.1,
      math.pi * 0.45,
      false,
      DeviceParts.line(Palette.white.withValues(alpha: 0.85), 1.8),
    );
    final filament = Path()
      ..moveTo(20, 26)
      ..lineTo(20, 20)
      ..lineTo(22, 17)
      ..lineTo(24, 20)
      ..lineTo(26, 17)
      ..lineTo(28, 20)
      ..lineTo(28, 26);
    canvas.drawPath(
      filament,
      DeviceParts.line(
        DeviceParts.mix(s.deviceMetalDeep, Palette.white, on),
        1.3,
      ),
    );
    p.screwBase(canvas, const Rect.fromLTWH(18, 31, 12, 9));
  }

  /// Cell with a terminal cap and four charge segments that fill in turn.
  static void _battery(Canvas canvas, DeviceParts p) {
    final s = p.style;
    final on = p.pose.level;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(19, 4, 10, 5),
        const Radius.circular(1.5),
      ),
      DeviceParts.fill(s.deviceMetalDeep),
    );
    p.housing(
      canvas,
      const Rect.fromLTWH(12, 8, 24, 34),
      6,
      s.deviceMetal,
      s.deviceMetalDeep,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(16, 12, 16, 26),
        const Radius.circular(3),
      ),
      DeviceParts.fill(s.well),
    );
    // Sequential charge, then a shimmer climbing the full stack.
    final shimmer = ((p.pose.time * 2.5) % 4).floor();
    for (var i = 0; i < 4; i++) {
      final lit = ((on * 4) - i).clamp(0.0, 1.0);
      final base = DeviceParts.mix(s.deviceMetalDeep, Palette.green, lit);
      final bright = on >= 1 && shimmer == i;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(18, 32.5 - i * 6.2, 12, 4.6),
          const Radius.circular(1.4),
        ),
        DeviceParts.fill(
          bright ? DeviceParts.mix(base, Palette.white, 0.45) : base,
        ),
      );
    }
  }

  /// Desk fan: guard ring, four blades at [DevicePose.spin], hub, stand.
  static void _fan(Canvas canvas, DeviceParts p) {
    final s = p.style;
    final on = p.pose.level;
    final stand = Path()
      ..moveTo(21, 33)
      ..lineTo(27, 33)
      ..lineTo(29, 40)
      ..lineTo(19, 40)
      ..close();
    canvas
      ..drawPath(stand, DeviceParts.fill(s.deviceMetalDeep))
      ..drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(13, 39, 22, 4),
          const Radius.circular(2),
        ),
        DeviceParts.fill(s.deviceMetal),
      );
    const c = Offset(24, 20);
    canvas
      ..drawCircle(c, 16, DeviceParts.fill(s.deviceMetal))
      ..drawCircle(c, 13.5, DeviceParts.fill(s.well));
    p.outline(canvas, Path()..addOval(Rect.fromCircle(center: c, radius: 16)));
    final blade = DeviceParts.mix(s.deviceMetal, Palette.electricBlue, on);
    canvas
      ..save()
      ..translate(c.dx, c.dy)
      ..rotate(p.pose.spin);
    final shape = Path()
      ..moveTo(0, -2)
      ..cubicTo(4, -6, 4, -12, 0, -12.5)
      ..cubicTo(-3, -11, -3, -5, 0, -2)
      ..close();
    for (var i = 0; i < 4; i++) {
      canvas
        ..drawPath(shape, DeviceParts.fill(blade))
        ..rotate(math.pi / 2);
    }
    canvas.restore();
    if (on > 0.5) {
      canvas.drawCircle(
        c,
        11,
        DeviceParts.fill(blade.withValues(alpha: 0.18 * on)),
      );
    }
    canvas
      ..drawCircle(c, 3.2, DeviceParts.fill(s.deviceMetal))
      ..drawCircle(c, 1.4, DeviceParts.fill(s.deviceMetalDeep));
    final guard = DeviceParts.line(s.deviceMetal.withValues(alpha: 0.5), 0.7);
    for (var i = 0; i < 4; i++) {
      final d = Offset(math.cos(i * math.pi / 4), math.sin(i * math.pi / 4));
      canvas.drawLine(c + d * 13, c - d * 13, guard);
    }
  }

  /// Robot head and shoulders; powered, it bobs and its eyes light up.
  static void _robot(Canvas canvas, DeviceParts p) {
    final s = p.style;
    final on = p.pose.level;
    final bob = math.sin(p.pose.time * 4) * 0.9 * on;
    final shell = DeviceParts.mix(s.deviceMetal, s.terminalBody, on);
    final deep = DeviceParts.mix(s.deviceMetalDeep, s.terminalDeep, on);
    p.housing(canvas, const Rect.fromLTWH(13, 33, 22, 9), 4, shell, deep);
    canvas
      ..save()
      ..translate(0, bob)
      ..drawLine(
        const Offset(24, 10),
        const Offset(24, 5),
        DeviceParts.line(deep, 1.6),
      );
    final blink = on > 0 && (p.pose.time * 1.5) % 1 < 0.5;
    canvas.drawCircle(
      const Offset(24, 4.5),
      blink ? 2.6 : 2.2,
      DeviceParts.fill(DeviceParts.mix(s.deviceMetalDeep, Palette.red, on)),
    );
    for (final x in [9.0, 36.0]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, 17, 3, 8),
          const Radius.circular(1.5),
        ),
        DeviceParts.fill(deep),
      );
    }
    p.housing(canvas, const Rect.fromLTWH(11, 10, 26, 23), 7, shell, deep);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(15, 15, 18, 11),
        const Radius.circular(4.5),
      ),
      DeviceParts.fill(s.well),
    );
    final eye = DeviceParts.mix(s.deviceMetalDeep, Palette.white, on);
    final closed = on > 0 && (p.pose.time % 3.2) > 3.05;
    for (final x in [20.0, 28.0]) {
      final e = Offset(x, 20.5);
      if (on > 0) {
        canvas.drawCircle(
          e,
          4.2,
          DeviceParts.fill(s.terminalBody.withValues(alpha: 0.35 * on)),
        );
      }
      canvas.drawOval(
        Rect.fromCenter(center: e, width: 4.4, height: closed ? 0.9 : 4.4),
        DeviceParts.fill(eye),
      );
    }
    canvas
      ..drawLine(
        const Offset(21, 29.5),
        const Offset(27, 29.5),
        DeviceParts.line(deep, 1.2),
      )
      ..restore();
  }
}
