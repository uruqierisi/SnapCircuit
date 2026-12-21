import 'dart:math' as math;
import 'dart:ui';

import 'package:snap_circuit/app/art/art_rasters.dart';
import 'package:snap_circuit/app/theme/art_tones.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/game/board/channel_symbol.dart';
import 'package:snap_circuit/game/board/sig_device_expansion_a.dart';
import 'package:snap_circuit/game/board/sig_device_expansion_b.dart';
import 'package:snap_circuit/game/board/sig_device_expansion_c.dart';
import 'package:snap_circuit/game/board/sig_device_expansion_d.dart';
import 'package:snap_circuit/game/board/sig_device_ink.dart';
import 'package:snap_circuit/game/board/sig_device_kinds.dart';
import 'package:snap_circuit/game/board/sig_device_kinds_more.dart';
import 'package:snap_circuit/game/board/sig_device_life.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';
import 'package:snap_circuit/game/progression/device_roster.dart';

export 'package:snap_circuit/game/board/sig_device_ink.dart';
export 'package:snap_circuit/game/progression/device_roster.dart'
    show DeviceModel;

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
    if (!s.animated && cache) {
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

  static void _object(DeviceInk x) {
    final image = deviceRasters.of(x.s.device);
    if (image != null) {
      _illustrated(x, image);
    } else {
      _drawn(x);
    }
  }

  /// The illustrated device (Phase 18.3, D-074). Off: dimmed and
  /// desaturated. Switching on: it blends to full colour with a short pop.
  /// Running: robots hover, fans hum, cells breathe. A fault flashes red.
  static void _illustrated(DeviceInk x, Image image) {
    final s = x.s;
    final c = x.c;
    final src = Rect.fromLTWH(
      0,
      0,
      image.width.toDouble(),
      image.height.toDouble(),
    );
    final since = s.since;
    // Phase 18F: no whole-raster squash; the device jolts up as it starts
    // and its parts come alive (SigDeviceLife).
    var dy = s.calm ? 0.0 : SigDeviceLife.lift(since);
    var turn = 0.0;
    if (s.on && !s.wrong && !s.calm) {
      final run = s.running;
      switch (s.device.family ?? _familyOf(s.device)) {
        case DeviceKind.robot:
          dy += math.sin(run * 3.2) * 0.035;
        case DeviceKind.fan:
          turn = math.sin(run * 46) * 0.008;
        case DeviceKind.battery:
        case DeviceKind.lamp || null:
          break;
      }
    }
    c
      ..save()
      ..translate(0, dy)
      ..rotate(turn)
      ..scale(_artScale);
    const dst = Rect.fromLTRB(-1, -1, 1, 1);
    const quality = FilterQuality.medium;
    final lit = x.lit.clamp(0.0, 1.0);
    if (lit < 1) {
      c.drawImageRect(
        image,
        src,
        dst,
        Paint()
          ..filterQuality = quality
          ..colorFilter = const ColorFilter.matrix(ArtTones.unpowered),
      );
    }
    if (lit > 0) {
      c.drawImageRect(
        image,
        src,
        dst,
        Paint()
          ..filterQuality = quality
          ..color = Color.fromRGBO(0, 0, 0, lit),
      );
    }
    SigDeviceLife.paint(x);
    if (s.wrong) {
      final flash = 0.3 + 0.25 * math.sin(x.t * 12);
      c.drawImageRect(
        image,
        src,
        dst,
        Paint()
          ..filterQuality = quality
          ..colorFilter = ColorFilter.mode(
            x.p.danger.withValues(alpha: flash),
            BlendMode.srcATop,
          ),
      );
    }
    c.restore();
  }

  /// Illustrations carry transparent margins, so they are drawn a little
  /// larger than the unit box; larger would cover the edge tiles' ports.
  static const double _artScale = 1.1;

  /// The receiver kind an original model belongs to (null: the source).
  static DeviceKind? _familyOf(DeviceModel model) => switch (model) {
    DeviceModel.lamp ||
    DeviceModel.neonLamp ||
    DeviceModel.circuitCore => DeviceKind.lamp,
    DeviceModel.robot || DeviceModel.advancedRobot => DeviceKind.robot,
    DeviceModel.fan ||
    DeviceModel.industrialFan ||
    DeviceModel.generator => DeviceKind.fan,
    DeviceModel.battery || DeviceModel.powerCell => DeviceKind.battery,
    _ => null,
  };

  static void _drawn(DeviceInk x) => switch (x.s.device) {
    DeviceModel.source => SigDeviceKinds.source(x),
    DeviceModel.lamp => SigDeviceKinds.lamp(x),
    DeviceModel.robot => SigDeviceKinds.robot(x),
    DeviceModel.fan => SigDeviceKinds.fan(x),
    DeviceModel.battery => SigDeviceKinds.battery(x),
    DeviceModel.neonLamp => SigDeviceKindsMore.neonLamp(x),
    DeviceModel.industrialFan => SigDeviceKindsMore.industrialFan(x),
    DeviceModel.powerCell => SigDeviceKindsMore.powerCell(x),
    DeviceModel.advancedRobot => SigDeviceKindsMore.advancedRobot(x),
    DeviceModel.generator => SigDeviceKindsMore.generator(x),
    DeviceModel.circuitCore => SigDeviceKindsMore.circuitCore(x),
    DeviceModel.chargingStation => SigDeviceExpansionA.chargingStation(x),
    DeviceModel.electricMotor => SigDeviceExpansionA.electricMotor(x),
    DeviceModel.helperDrone => SigDeviceExpansionA.helperDrone(x),
    DeviceModel.capacitorBank => SigDeviceExpansionA.capacitorBank(x),
    DeviceModel.holoSign => SigDeviceExpansionA.holoSign(x),
    DeviceModel.teslaCoil => SigDeviceExpansionB.teslaCoil(x),
    DeviceModel.robotArm => SigDeviceExpansionB.robotArm(x),
    DeviceModel.solarRover => SigDeviceExpansionB.solarRover(x),
    DeviceModel.plasmaGlobe => SigDeviceExpansionB.plasmaGlobe(x),
    DeviceModel.miningDrill => SigDeviceExpansionB.miningDrill(x),
    DeviceModel.quantumComputer => SigDeviceExpansionC.quantumComputer(x),
    DeviceModel.windTurbine => SigDeviceExpansionC.windTurbine(x),
    DeviceModel.maglevGyro => SigDeviceExpansionC.maglevGyro(x),
    DeviceModel.satellite => SigDeviceExpansionC.satellite(x),
    DeviceModel.fusionReactor => SigDeviceExpansionC.fusionReactor(x),
    DeviceModel.laserEmitter => SigDeviceExpansionD.laserEmitter(x),
    DeviceModel.maintenanceMech => SigDeviceExpansionD.maintenanceMech(x),
    DeviceModel.plasmaTurbine => SigDeviceExpansionD.plasmaTurbine(x),
    DeviceModel.starShuttle => SigDeviceExpansionD.starShuttle(x),
    DeviceModel.infinityCore => SigDeviceExpansionD.infinityCore(x),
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
      ChannelSymbol.of(x.p, x.s.channel).path(at, 0.13),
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
