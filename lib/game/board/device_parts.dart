import 'dart:math' as math;
import 'dart:ui';

import 'package:snap_circuit/app/theme/board_style.dart';
import 'package:snap_circuit/app/theme/tokens/palette.dart';
import 'package:snap_circuit/game/board/channel_symbol.dart';
import 'package:snap_circuit/game/board/device_painter.dart';
import 'package:snap_circuit/game/board/tile_painter.dart';

/// Shared building blocks of the device illustrations (48-unit grid): one
/// housing, rivet, outline and channel-plate language for every terminal.
/// Everything stays within the terminal's visual bounds
/// (`BoardLayout.visualHalf`).
final class DeviceParts {
  const DeviceParts(this.style, this.pose);

  final BoardStyle style;
  final DevicePose pose;

  static Paint fill(Color c) => Paint()..color = c;

  static Color mix(Color a, Color b, double t) => Color.lerp(a, b, t) ?? b;

  static Paint line(Color c, double w) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..color = c;

  /// The contour colour: ink on light, a deep shadow line on dark.
  Color get contour => style.isDark ? style.well : style.conduitBand;

  /// Soft contact shadow under the device.
  void shadow(Canvas canvas) => canvas.drawOval(
    Rect.fromCenter(center: const Offset(24, 45), width: 34, height: 5),
    fill(style.well.withValues(alpha: style.isDark ? 0.55 : 0.22)),
  );

  /// A short expanding ring in the channel colour (win flourish).
  void celebrateRing(Canvas canvas, Color accent) {
    final t = 1 - pose.celebrate;
    canvas.drawCircle(
      const Offset(24, 23),
      16 + 10 * t,
      line(accent.withValues(alpha: 0.7 * pose.celebrate), 2.2),
    );
  }

  /// Machined housing: lit top, body colour, a deep lip and a contour.
  void housing(Canvas canvas, Rect r, double radius, Color body, Color deep) {
    final rr = RRect.fromRectAndRadius(r, Radius.circular(radius));
    canvas
      ..drawRRect(rr.shift(const Offset(0, 2.5)), fill(deep))
      ..drawRRect(
        rr,
        Paint()
          ..shader = Gradient.linear(r.topCenter, r.bottomCenter, [
            TilePainter.shade(body, 0.08),
            body,
          ]),
      )
      ..drawRRect(rr, line(contour.withValues(alpha: 0.55), 1));
    canvas.drawLine(
      Offset(r.left + radius, r.top + 1.2),
      Offset(r.right - radius, r.top + 1.2),
      line(Palette.white.withValues(alpha: style.isDark ? 0.18 : 0.5), 0.9),
    );
  }

  void rivet(Canvas canvas, Offset at) => canvas
    ..drawCircle(at, 1.5, fill(style.terminalDeep))
    ..drawCircle(at - const Offset(0.4, 0.4), 0.6, fill(style.deviceGlass));

  void outline(Canvas canvas, Path path) =>
      canvas.drawPath(path, line(contour.withValues(alpha: 0.7), 1.2));

  /// A threaded lamp base.
  void screwBase(Canvas canvas, Rect r) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(r, const Radius.circular(2)),
      fill(style.deviceMetal),
    );
    final thread = line(style.deviceMetalDeep, 1);
    for (var y = r.top + 2.5; y < r.bottom - 1; y += 2.5) {
      canvas.drawLine(Offset(r.left + 1, y), Offset(r.right - 1, y), thread);
    }
  }

  /// The riveted channel plate at the device's lower right: the channel's
  /// colour and symbol, part of the device rather than a detached dot.
  void channelPlate(Canvas canvas, ChannelSymbol symbol, Color accent) {
    const c = Offset(40, 39);
    final plate = RRect.fromRectAndRadius(
      Rect.fromCenter(center: c, width: 14, height: 14),
      const Radius.circular(3.5),
    );
    canvas
      ..drawRRect(plate.shift(const Offset(0, 1.2)), fill(style.well))
      ..drawRRect(plate, fill(style.isDark ? style.terminalDeep : contour))
      ..drawRRect(plate.deflate(1.4), line(accent, 1.2));
    final path = symbol.path(c, 4.2);
    canvas
      ..drawPath(path, fill(accent))
      ..drawPath(path, line(style.poweredCore.withValues(alpha: 0.9), 0.8));
  }

  /// Wrong channel or short: a red warning chevron over the device.
  void wrongMark(Canvas canvas) {
    final blink = 0.6 + 0.4 * math.sin(pose.time * 8).abs();
    final tri = ChannelSymbol.triangle.path(const Offset(9, 9), 6.5);
    canvas
      ..drawPath(tri, fill(style.danger.withValues(alpha: blink)))
      ..drawPath(tri, line(style.poweredCore, 1))
      ..drawLine(
        const Offset(9, 6.5),
        const Offset(9, 9.8),
        line(style.poweredCore, 1.3),
      )
      ..drawCircle(const Offset(9, 12), 0.8, fill(style.poweredCore));
  }
}
