import 'dart:math' as math;
import 'dart:ui';

/// Colour-independent identity of a channel (GDD §6): each channel pairs its
/// colour with a shape on sources, devices and powered tile markers.
enum ChannelSymbol {
  circle,
  diamond,
  square,
  triangle,
  hexagon,
  pentagon;

  /// The symbol of [channel], in channel order (wraps for safety).
  static ChannelSymbol forChannel(int channel) =>
      values[channel % values.length];

  /// Name read by screen readers.
  String get label => name;

  /// The symbol as a closed path of radius [r] around [center].
  Path path(Offset center, double r) {
    switch (this) {
      case ChannelSymbol.circle:
        return Path()..addOval(Rect.fromCircle(center: center, radius: r));
      case ChannelSymbol.square:
        return Path()..addRRect(
          RRect.fromRectAndRadius(
            Rect.fromCircle(center: center, radius: r * 0.86),
            Radius.circular(r * 0.18),
          ),
        );
      case ChannelSymbol.diamond:
        return _polygon(center, r * 1.12, 4, 0);
      case ChannelSymbol.triangle:
        return _polygon(center.translate(0, r * 0.16), r * 1.12, 3, 0);
      case ChannelSymbol.hexagon:
        return _polygon(center, r, 6, math.pi / 6);
      case ChannelSymbol.pentagon:
        return _polygon(center.translate(0, r * 0.06), r * 1.04, 5, 0);
    }
  }

  static Path _polygon(Offset c, double r, int sides, double offset) {
    final path = Path();
    for (var i = 0; i < sides; i++) {
      final a = -math.pi / 2 + offset + i * 2 * math.pi / sides;
      final p = Offset(c.dx + r * math.cos(a), c.dy + r * math.sin(a));
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    return path..close();
  }
}
