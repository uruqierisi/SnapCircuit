import 'dart:math' as math;
import 'dart:ui';

import 'package:snap_circuit/design_lab/art/device_glyphs.dart';
import 'package:snap_circuit/design_lab/art/glyph_path.dart';
import 'package:snap_circuit/game/boosters/booster_type.dart';
import 'package:snap_circuit/game/circuit/receiver.dart';
import 'package:snap_circuit/game/progression/device_roster.dart';

export 'package:snap_circuit/game/boosters/booster_type.dart';
export 'package:snap_circuit/game/progression/device_roster.dart';
export 'package:snap_circuit/shared/signature/booster_label.dart';

/// How a concept treats one piece of a glyph.
enum GlyphRole {
  /// Body and casing.
  housing,

  /// The part that lights up when powered (bulb, eyes, blades, charge).
  active,

  /// Fine mechanical detail (threads, grilles, screws).
  detail,
}

/// One closed or stroked piece of a glyph in unit space (−1…1).
final class GlyphPart {
  const GlyphPart(this.path, this.role, {this.stroke = 0});

  final Path path;
  final GlyphRole role;

  /// Stroke width in unit space; 0 means the part is a filled shape.
  final double stroke;

  bool get isStroke => stroke > 0;
}

/// Every device in the GDD collection (§13). The first four are the campaign
/// `DeviceKind`s; the rest are designed now so the art system scales.
/// The eleven devices (production roster, D-055).
typedef LabDevice = DeviceModel;

/// The five boosters (production ids; labels from [BoosterLabel]).
typedef LabBooster = BoosterType;

/// HUD icons.
enum LabIcon { heart, coin, gear, pause, star, lock }

/// Original silhouettes shared by all concepts; each concept supplies the
/// material. Paths are rebuilt per call: callers cache by size if needed.
abstract final class Glyphs {
  static List<GlyphPart> device(LabDevice d, {double spin = 0}) => switch (d) {
    LabDevice.source => DeviceGlyphs.source(),
    LabDevice.lamp => DeviceGlyphs.lamp(),
    LabDevice.robot => DeviceGlyphs.robot(),
    LabDevice.fan => DeviceGlyphs.fan(spin),
    LabDevice.battery => DeviceGlyphs.battery(),
    LabDevice.neonLamp => DeviceGlyphs.neonLamp(),
    LabDevice.industrialFan => DeviceGlyphs.industrialFan(spin),
    LabDevice.powerCell => DeviceGlyphs.powerCell(),
    LabDevice.advancedRobot => DeviceGlyphs.advancedRobot(),
    LabDevice.generator => DeviceGlyphs.generator(),
    LabDevice.circuitCore => DeviceGlyphs.circuitCore(),
    _ => device(DeviceModel.fromKind(d.family ?? DeviceKind.lamp), spin: spin),
  };

  static List<GlyphPart> booster(LabBooster b) => switch (b) {
    LabBooster.hammer => _hammer(),
    LabBooster.hint => DeviceGlyphs.lamp(),
    LabBooster.freeTurn => _freeTurn(),
    LabBooster.undo => _undo(),
    LabBooster.shuffle => _shuffle(),
  };

  static List<GlyphPart> icon(LabIcon i) => switch (i) {
    LabIcon.heart => [GlyphPart(heart(), GlyphRole.active)],
    LabIcon.coin => _coin(),
    LabIcon.gear => [GlyphPart(_gear(), GlyphRole.housing)],
    LabIcon.pause => [
      GlyphPart(GlyphPath.rr(-0.5, -0.62, 0.34, 1.24, 0.1), GlyphRole.housing),
      GlyphPart(GlyphPath.rr(0.16, -0.62, 0.34, 1.24, 0.1), GlyphRole.housing),
    ],
    LabIcon.star => [GlyphPart(star(), GlyphRole.active)],
    LabIcon.lock => _lock(),
  };

  /// A lightning bolt, the SNAP CIRCUIT energy mark.
  static Path bolt() => GlyphPath.poly(const [
    Offset(0.14, -0.66),
    Offset(-0.36, 0.08),
    Offset(-0.04, 0.08),
    Offset(-0.16, 0.66),
    Offset(0.36, -0.12),
    Offset(0.04, -0.12),
  ]);

  static Path heart() => Path()
    ..moveTo(0, 0.78)
    ..cubicTo(-0.55, 0.36, -0.95, 0.02, -0.92, -0.34)
    ..cubicTo(-0.88, -0.78, -0.3, -0.92, 0, -0.5)
    ..cubicTo(0.3, -0.92, 0.88, -0.78, 0.92, -0.34)
    ..cubicTo(0.95, 0.02, 0.55, 0.36, 0, 0.78)
    ..close();

  static Path star() {
    final pts = <Offset>[];
    for (var i = 0; i < 10; i++) {
      final r = i.isEven ? 0.96 : 0.44;
      final a = -math.pi / 2 + i * math.pi / 5;
      pts.add(Offset(r * math.cos(a), r * math.sin(a) + 0.06));
    }
    return GlyphPath.poly(pts);
  }

  // Boosters -----------------------------------------------------------------

  static List<GlyphPart> _hammer() {
    final r = GlyphPath.rotate(-math.pi / 4);
    return [
      GlyphPart(
        GlyphPath.rr(-0.09, -0.24, 0.18, 1.12, 0.08).transform(r),
        GlyphRole.housing,
      ),
      GlyphPart(
        GlyphPath.rr(-0.52, -0.74, 1.04, 0.4, 0.1).transform(r),
        GlyphRole.active,
      ),
    ];
  }

  static List<GlyphPart> _freeTurn() => [
    GlyphPart(GlyphPath.rr(-0.34, -0.34, 0.68, 0.68, 0.12), GlyphRole.housing),
    GlyphPart(
      Path()..addArc(
        Rect.fromCircle(center: Offset.zero, radius: 0.72),
        -math.pi * 0.35,
        math.pi * 1.55,
      ),
      GlyphRole.active,
      stroke: 0.15,
    ),
    GlyphPart(
      GlyphPath.poly(const [
        Offset(0.38, -0.86),
        Offset(0.78, -0.46),
        Offset(0.24, -0.38),
      ]),
      GlyphRole.active,
    ),
  ];

  static List<GlyphPart> _undo() => [
    GlyphPart(
      Path()
        ..moveTo(-0.46, -0.26)
        ..lineTo(0.18, -0.26)
        ..cubicTo(0.78, -0.26, 0.78, 0.6, 0.18, 0.6)
        ..lineTo(-0.3, 0.6),
      GlyphRole.active,
      stroke: 0.17,
    ),
    GlyphPart(
      GlyphPath.poly(const [
        Offset(-0.8, -0.26),
        Offset(-0.38, -0.62),
        Offset(-0.38, 0.1),
      ]),
      GlyphRole.active,
    ),
  ];

  static List<GlyphPart> _shuffle() => [
    for (final flip in [1.0, -1.0]) ...[
      GlyphPart(
        Path()
          ..moveTo(-0.82, 0.44 * flip)
          ..cubicTo(-0.1, 0.44 * flip, 0.0, -0.44 * flip, 0.5, -0.44 * flip),
        GlyphRole.active,
        stroke: 0.15,
      ),
      GlyphPart(
        GlyphPath.poly([
          Offset(0.86, -0.44 * flip),
          Offset(0.46, -0.76 * flip),
          Offset(0.46, -0.12 * flip),
        ]),
        GlyphRole.active,
      ),
    ],
  ];

  // HUD ----------------------------------------------------------------------

  static List<GlyphPart> _coin() => [
    GlyphPart(GlyphPath.circle(0, 0, 0.92), GlyphRole.active),
    GlyphPart(GlyphPath.circle(0, 0, 0.68), GlyphRole.detail, stroke: 0.09),
    GlyphPart(bolt().transform(GlyphPath.scale(0.78)), GlyphRole.housing),
  ];

  static Path _gear() {
    final teeth = <Offset>[];
    const n = 8;
    for (var i = 0; i < n * 4; i++) {
      final a = i * math.pi * 2 / (n * 4);
      final r = (i % 4 == 1 || i % 4 == 2) ? 0.94 : 0.72;
      teeth.add(Offset(r * math.cos(a), r * math.sin(a)));
    }
    return Path.combine(
      PathOperation.difference,
      GlyphPath.poly(teeth),
      GlyphPath.circle(0, 0, 0.3),
    );
  }

  static List<GlyphPart> _lock() => [
    GlyphPart(
      Path()..addArc(
        Rect.fromCircle(center: const Offset(0, -0.2), radius: 0.4),
        math.pi,
        math.pi,
      ),
      GlyphRole.housing,
      stroke: 0.18,
    ),
    GlyphPart(
      GlyphPath.line(-0.4, -0.2, -0.4, 0.05),
      GlyphRole.housing,
      stroke: 0.18,
    ),
    GlyphPart(
      GlyphPath.line(0.4, -0.2, 0.4, 0.05),
      GlyphRole.housing,
      stroke: 0.18,
    ),
    GlyphPart(GlyphPath.rr(-0.66, 0.0, 1.32, 0.9, 0.16), GlyphRole.active),
    GlyphPart(GlyphPath.circle(0, 0.4, 0.12), GlyphRole.detail),
  ];
}
