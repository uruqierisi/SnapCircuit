import 'dart:math' as math;
import 'dart:ui';

import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/design_lab/art/glyphs.dart';
import 'package:snap_circuit/design_lab/signature/sig_device_kinds.dart';
import 'package:snap_circuit/design_lab/signature/sig_device_kinds_more.dart';
import 'package:snap_circuit/game/board/channel_symbol.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';

export 'package:snap_circuit/design_lab/art/glyphs.dart' show LabDevice;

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
  });

  final LabDevice device;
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

  bool get on => lit > 0.01;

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

/// Concept D device artwork (Phase 5.4): every device has its own
/// silhouette (no shared container), a contact block on the side that
/// plugs into the board, a channel-coloured halo and status light when
/// powered, and a channel symbol tag. Idle devices are cached rasters.
final class SigDeviceArt {
  SigDeviceArt(this.p, {required this.pixelRatio});

  final SignaturePalette p;
  final double pixelRatio;
  final Map<Object, Image> _idle = {};

  /// Collection detail is drawn from this extent (dp) up.
  static const double detailFrom = 30;

  /// Paints [s] centred at [centre]; [extent] is half the device box.
  /// Idle devices come from a raster cache unless [cache] is false.
  void paint(
    Canvas canvas,
    Offset centre,
    double extent,
    SigDeviceState s, {
    bool cache = true,
  }) {
    final animated = s.on || s.wrong || s.highlight || s.celebrate;
    if (!animated && cache) {
      final key = (s.device, s.channel, s.badge, s.facing, extent.round());
      final img = _idle[key] ??= _record(extent, s);
      final full = extent * 2 * _pad;
      canvas.drawImageRect(
        img,
        Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
        Rect.fromCenter(center: centre, width: full, height: full),
        Paint()..filterQuality = FilterQuality.medium,
      );
      return;
    }
    draw(canvas, centre, extent, s, p);
  }

  /// Raster padding around the box (glow, tag, connector).
  static const double _pad = 1.3;

  Image _record(double extent, SigDeviceState s) {
    final full = extent * 2 * _pad;
    final rec = PictureRecorder();
    final c = Canvas(rec)..scale(pixelRatio);
    draw(c, Offset(full / 2, full / 2), extent, s, p);
    final px = (full * pixelRatio).ceil();
    return rec.endRecording().toImageSync(px, px);
  }

  /// Draws [s] live (no cache).
  static void draw(
    Canvas canvas,
    Offset centre,
    double extent,
    SigDeviceState s,
    SignaturePalette p,
  ) {
    final energy = p.energyOf(s.channel);
    canvas
      ..save()
      ..translate(centre.dx, centre.dy)
      ..scale(extent);
    final ink = DeviceInk(canvas, p, s, energy, detail: extent >= detailFrom);
    _aura(ink);
    final facing = s.facing;
    if (facing != null) _connector(ink, facing);
    canvas
      ..save()
      ..scale(0.96);
    _object(ink);
    canvas.restore();
    if (s.badge) _tag(ink);
    canvas.restore();
  }

  /// Hint brackets, celebration ring, ground shadow and powered halo.
  static void _aura(DeviceInk x) {
    final c = x.c;
    final p = x.p;
    if (x.s.highlight) {
      final k = 0.5 + 0.5 * math.sin(x.t * 6);
      _brackets(x, p.hint, 0.06 + 0.03 * k);
    }
    if (x.s.celebrate) {
      final k = (x.t * 1.4) % 1;
      c.drawCircle(
        Offset.zero,
        0.8 + 0.45 * k,
        x.line(x.energy.withValues(alpha: 0.8 * (1 - k)), 0.06),
      );
    }
    c.drawOval(
      Rect.fromCenter(center: const Offset(0, 0.86), width: 1.5, height: 0.22),
      Paint()
        ..shader = Gradient.radial(const Offset(0, 0.86), 0.75, [
          p.shadow,
          p.shadow.withValues(alpha: 0),
        ]),
    );
    x.glow(Offset.zero, 1.25, x.s.wrong ? p.danger : x.energy, x.lit * 0.75);
  }

  /// Corner brackets (hint focus), not a ring.
  static void _brackets(DeviceInk x, Color colour, double w) {
    const k = 0.32;
    const e = 1.05;
    final paint = x.line(colour, w);
    for (final (sx, sy) in const [
      (-1.0, -1.0),
      (1.0, -1.0),
      (-1.0, 1.0),
      (1.0, 1.0),
    ]) {
      x.c.drawPath(
        Path()
          ..moveTo(sx * e, sy * (e - k))
          ..lineTo(sx * e, sy * e)
          ..lineTo(sx * (e - k), sy * e),
        paint,
      );
    }
  }

  /// The contact block on the board side: where the trace plugs in.
  static void _connector(DeviceInk x, Direction facing) {
    final o = switch (facing) {
      Direction.north => const Offset(0, 1),
      Direction.south => const Offset(0, -1),
      Direction.east => const Offset(-1, 0),
      Direction.west => const Offset(1, 0),
    };
    final along = o.dx == 0;
    final at = o * 0.86;
    final rect = Rect.fromCenter(
      center: at,
      width: along ? 0.56 : 0.3,
      height: along ? 0.3 : 0.56,
    );
    final colour = x.s.wrong
        ? x.p.danger
        : DeviceInk.mix(x.graphite, x.energy, x.lit);
    x.c
      ..drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(0.08)),
        x.fill(colour),
      )
      ..drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(0.08)),
        x.line(x.ink, DeviceInk.inkWidth),
      );
  }

  static void _object(DeviceInk x) => switch (x.s.device) {
    LabDevice.source => SigDeviceKinds.source(x),
    LabDevice.lamp => SigDeviceKinds.lamp(x),
    LabDevice.robot => SigDeviceKinds.robot(x),
    LabDevice.fan => SigDeviceKinds.fan(x),
    LabDevice.battery => SigDeviceKinds.battery(x),
    LabDevice.neonLamp => SigDeviceKindsMore.neonLamp(x),
    LabDevice.industrialFan => SigDeviceKindsMore.industrialFan(x),
    LabDevice.powerCell => SigDeviceKindsMore.powerCell(x),
    LabDevice.advancedRobot => SigDeviceKindsMore.advancedRobot(x),
    LabDevice.generator => SigDeviceKindsMore.generator(x),
    LabDevice.circuitCore => SigDeviceKindsMore.circuitCore(x),
  };

  /// Channel symbol tag (shape, not colour only); a fault shows a red X.
  static void _tag(DeviceInk x) {
    final c = x.c;
    const at = Offset(0.72, -0.72);
    final rect = Rect.fromCenter(center: at, width: 0.5, height: 0.5);
    final rr = RRect.fromRectAndRadius(rect, const Radius.circular(0.12));
    final colour = x.s.wrong ? x.p.danger : x.energy;
    c
      ..drawRRect(rr, x.fill(x.p.casing))
      ..drawRRect(rr, x.line(colour, 0.06));
    if (x.s.wrong) {
      final paint = x.line(x.p.danger, 0.08);
      c
        ..drawLine(
          at + const Offset(-0.1, -0.1),
          at + const Offset(0.1, 0.1),
          paint,
        )
        ..drawLine(
          at + const Offset(0.1, -0.1),
          at + const Offset(-0.1, 0.1),
          paint,
        );
      return;
    }
    c.drawPath(
      ChannelSymbol.forChannel(x.s.channel).path(at, 0.13),
      x.fill(colour),
    );
  }

  void dispose() {
    for (final img in _idle.values) {
      img.dispose();
    }
    _idle.clear();
  }
}
