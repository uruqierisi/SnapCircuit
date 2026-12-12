import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:snap_circuit/app/theme/board_style.dart';
import 'package:snap_circuit/app/theme/snap_colors.dart';
import 'package:snap_circuit/app/theme/tokens/dimensions.dart';
import 'package:snap_circuit/game/board/device_painter.dart';

/// A terminal artwork (device or source) as a Flutter widget, for the HUD.
class TerminalIcon extends StatelessWidget {
  const TerminalIcon({
    required this.art,
    required this.channel,
    required this.powered,
    this.size = HudTokens.deviceIcon,
    super.key,
  });

  final TerminalArt art;
  final int channel;
  final bool powered;
  final double size;

  @override
  Widget build(BuildContext context) {
    final style = BoardStyle.forBrightness(Theme.of(context).brightness);
    return TweenAnimationBuilder<double>(
      tween: Tween(end: powered ? 1 : 0),
      duration: Motion.standard,
      builder: (context, level, _) => CustomPaint(
        size: Size.square(size),
        painter: _TerminalPainter(art, style, channel, level),
      ),
    );
  }
}

class _TerminalPainter extends CustomPainter {
  _TerminalPainter(this.art, this.style, this.channel, this.level);

  final TerminalArt art;
  final BoardStyle style;
  final int channel;
  final double level;

  @override
  void paint(Canvas canvas, Size size) => DevicePainter.paint(
    canvas,
    size.width,
    art,
    style: style,
    channel: channel,
    pose: DevicePose(level: level, time: 0.6),
    showPlate: false,
  );

  @override
  bool shouldRepaint(_TerminalPainter old) =>
      old.level != level ||
      old.style != style ||
      old.channel != channel ||
      old.art != art;
}

/// Coin glyph: a gold disc with a raised rim and star.
class CoinIcon extends StatelessWidget {
  const CoinIcon({this.size = HudTokens.icon, super.key});

  final double size;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _CoinPainter(context.snapColors.reward),
  );
}

class _CoinPainter extends CustomPainter {
  _CoinPainter(this.gold);

  final Color gold;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width / 2;
    final c = Offset(r, r);
    final hsl = HSLColor.fromColor(gold);
    final deep = hsl.withLightness(hsl.lightness * 0.72).toColor();
    canvas
      ..drawCircle(c.translate(0, r * 0.08), r * 0.96, Paint()..color = deep)
      ..drawCircle(c, r * 0.96, Paint()..color = gold)
      ..drawCircle(
        c,
        r * 0.7,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.1
          ..color = deep.withValues(alpha: 0.55),
      );
    final star = Path();
    for (var i = 0; i < 10; i++) {
      final a = -math.pi / 2 + i * math.pi / 5;
      final rr = i.isEven ? r * 0.42 : r * 0.18;
      final p = c + Offset(math.cos(a) * rr, math.sin(a) * rr);
      i == 0 ? star.moveTo(p.dx, p.dy) : star.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(star..close(), Paint()..color = deep);
  }

  @override
  bool shouldRepaint(_CoinPainter old) => old.gold != gold;
}
