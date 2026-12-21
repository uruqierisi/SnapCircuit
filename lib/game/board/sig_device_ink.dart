import 'dart:math' as math;
import 'dart:ui';

import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';
import 'package:snap_circuit/game/progression/device_roster.dart';

/// State of one device as Concept D shows it.
final class SigDeviceState {
  const SigDeviceState({
    required this.device,
    required this.channel,
    this.lit = 0,
    this.since,
    this.time = 0,
    this.wrong = false,
    this.highlight = false,
    this.celebrate = false,
    this.badge = true,
    this.facing,
    this.offFor,
    this.calm = false,
  });

  final DeviceModel device;
  final int channel;

  /// Activation level 0 (off) … 1 (fully on).
  final double lit;

  /// Seconds since it switched on (activation animation); null when it is
  /// shown already running (previews) or off.
  final double? since;
  final double time;

  /// Reached by another channel only, or shorted: a fault.
  final bool wrong;

  /// Tutorial or hint focus.
  final bool highlight;
  final bool celebrate;

  /// Channel symbol tag (colour-independent identity).
  final bool badge;

  /// Board side the device is plugged into (its connector faces the
  /// board); null for free-standing art (HUD, collection).
  final Direction? facing;

  /// Seconds since it lost power (its shutdown personality, Phase 18F);
  /// null while running or long off.
  final double? offFor;

  /// Reduced motion: parts show their steady look, nothing moves.
  final bool calm;

  bool get on => lit > 0.01;

  /// Still playing its shutdown (power-down personality).
  bool get shuttingDown => offFor != null && offFor! < 0.9;

  /// Whether the drawing moves with [time]; otherwise it is the same at
  /// every moment (and the art may come from a cached image).
  bool get animated => on || wrong || highlight || celebrate || shuttingDown;

  /// Seconds the device has been running, for steady animations.
  double get running => since ?? time + 10;
}

/// Drawing context in unit space (−1…1 is the device box, y down). Shading
/// uses gradients only (no live blur), so devices stay cheap.
final class DeviceInk {
  DeviceInk(this.c, this.p, this.s, this.energy, {required this.detail});

  final Canvas c;
  final SignaturePalette p;
  final SigDeviceState s;
  final Color energy;

  /// Collection-size drawing: finer details (screws, grilles, highlights).
  final bool detail;

  double get lit => s.lit;
  double get t => s.time;
  bool get on => s.on;
  static Color mix(Color a, Color b, double k) => Color.lerp(a, b, k) ?? a;

  /// Outline ink: one crisp line weight across the roster.
  Color get ink => p.casing;
  static const double inkWidth = 0.055;

  /// Light ceramic shell and dark graphite: the two device materials.
  Color get shell => p.shell;
  Color get graphite => mix(p.tray, p.trayRim, 0.25);

  /// A body with a top light, a bottom shade and the ink outline.
  void solid(Path path, Color base, {double light = 0.22, double shade = 0.3}) {
    final b = path.getBounds();
    c
      ..drawPath(
        path,
        Paint()
          ..shader = Gradient.linear(
            b.topCenter,
            b.bottomCenter,
            [mix(base, p.core, light), base, mix(base, ink, shade)],
            [0, 0.55, 1],
          ),
      )
      ..drawPath(path, line(ink, inkWidth));
  }

  /// A specular streak, the cue that sells glass and enamel.
  void streak(Offset a, Offset b, {double width = 0.07, double alpha = 0.55}) =>
      c.drawLine(
        a,
        b,
        Paint()
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round
          ..color = p.core.withValues(alpha: alpha),
      );

  /// Soft emitted light (radial gradient, no blur).
  void glow(Offset at, double radius, Color colour, double strength) {
    if (strength <= 0) return;
    c.drawCircle(
      at,
      radius,
      Paint()
        ..shader = Gradient.radial(
          at,
          radius,
          [
            colour.withValues(alpha: 0.7 * strength),
            colour.withValues(alpha: 0.22 * strength),
            colour.withValues(alpha: 0),
          ],
          [0, 0.45, 1],
        ),
    );
  }

  /// Status light: dark when off, channel-coloured when on, red on fault.
  void led(Offset at, double r) {
    final colour = s.wrong ? p.danger : energy;
    final on = s.wrong || s.on;
    if (on) glow(at, r * 3, colour, s.wrong ? 1 : lit);
    c
      ..drawCircle(at, r, fill(on ? colour : mix(p.glassOff, ink, 0.3)))
      ..drawCircle(at, r, line(ink, inkWidth * 0.6));
    if (on) {
      c.drawCircle(at + Offset(-r * 0.3, -r * 0.3), r * 0.35, fill(p.core));
    }
  }

  /// A screw head (collection detail only).
  void screw(Offset at, double r) {
    if (!detail) return;
    c
      ..drawCircle(at, r, fill(mix(shell, ink, 0.25)))
      ..drawLine(
        at + Offset(-r * 0.6, 0),
        at + Offset(r * 0.6, 0),
        line(ink, r * 0.35),
      );
  }

  Paint fill(Color colour) => Paint()..color = colour;

  Paint line(Color colour, double width) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..color = colour;

  static Path rr(double l, double t, double w, double h, double r) =>
      Path()..addRRect(RRect.fromLTRBR(l, t, l + w, t + h, Radius.circular(r)));

  static Path circle(double x, double y, double r) =>
      Path()..addOval(Rect.fromCircle(center: Offset(x, y), radius: r));

  /// The device lightning bolt (unit size, centred).
  static Path bolt() => poly(const [
    Offset(0.14, -0.66),
    Offset(-0.36, 0.08),
    Offset(-0.04, 0.08),
    Offset(-0.16, 0.66),
    Offset(0.36, -0.12),
    Offset(0.04, -0.12),
  ]);

  static Path poly(List<Offset> pts) {
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (final o in pts.skip(1)) {
      path.lineTo(o.dx, o.dy);
    }
    return path..close();
  }

  /// Regular polygon with [n] corners of radius [r], first corner at [a0].
  static Path ngon(int n, double r, {double a0 = 0, Offset at = Offset.zero}) =>
      poly([
        for (var i = 0; i < n; i++)
          at +
              Offset(
                r * math.cos(a0 + i * 2 * math.pi / n),
                r * math.sin(a0 + i * 2 * math.pi / n),
              ),
      ]);
}
