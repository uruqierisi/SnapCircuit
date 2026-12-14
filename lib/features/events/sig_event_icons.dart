import 'dart:ui';

import 'package:snap_circuit/app/art/art_rasters.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/game/events/energy_crate.dart';
import 'package:snap_circuit/game/events/event_definition.dart';
import 'package:snap_circuit/shared/signature/sig_icons.dart';
import 'package:snap_circuit/shared/signature/sig_ink.dart';

/// Power-event art in the Concept D style (unit space, −1…1, y down).
/// All original: an energy cell reactor and armoured charge crates.
abstract final class SigEventIcons {
  /// The Power Reactor: a glass core column in a steel frame, filled with
  /// energy to [fill] (0…1).
  static void reactor(Canvas c, SignaturePalette p, {double fill = 0.6}) {
    final ink = SigInk(c, p);
    final energy = p.energyOf(0);
    ink
      ..glow(const Offset(0, 0.1), 1.05, energy, 0.35 + 0.5 * fill)
      ..solid(SigInk.rr(-0.62, -0.94, 1.24, 0.3, 0.1), p.surfaceEdge)
      ..solid(SigInk.rr(-0.62, 0.64, 1.24, 0.3, 0.1), p.surfaceEdge);
    final glass = SigInk.rr(-0.4, -0.66, 0.8, 1.32, 0.3);
    c.drawPath(glass, Paint()..color = p.groove.withValues(alpha: 0.85));
    final k = fill.clamp(0.0, 1.0);
    if (k > 0) {
      final top = 0.62 - 1.24 * k;
      c
        ..save()
        ..clipPath(glass)
        ..drawRect(
          Rect.fromLTRB(-0.4, top, 0.4, 0.66),
          Paint()
            ..shader = Gradient.linear(
              Offset(0, top),
              const Offset(0, 0.66),
              [p.core, energy, p.accent],
              const [0, 0.25, 1],
            ),
        )
        ..restore();
    }
    c.drawPath(glass, ink.line(SigInk.mix(energy, p.core, 0.4), 0.08));
    ink
      ..streak(const Offset(-0.22, -0.5), const Offset(-0.22, 0.4))
      ..solid(SigInk.rr(-0.74, -0.3, 0.16, 0.6, 0.06), p.accent)
      ..solid(SigInk.rr(0.58, -0.3, 0.16, 0.6, 0.06), p.accent);
  }

  /// The body colour of a crate tier.
  static Color tierColour(CrateTier tier, SignaturePalette p) => switch (tier) {
    CrateTier.spark => p.energyOf(0),
    CrateTier.charge => p.accent,
    CrateTier.surge => p.coin,
  };

  /// An Energy Crate: an armoured case with a bolt emblem. [opened] lifts
  /// the lid and lets the charge glow out; [ready] adds a waiting glow.
  static void crate(
    Canvas c,
    SignaturePalette p,
    CrateTier tier, {
    bool opened = false,
    bool ready = false,
  }) {
    final ink = SigInk(c, p);
    final body = tierColour(tier, p);
    if (ready || opened) {
      ink.glow(const Offset(0, -0.1), 1.1, body, opened ? 0.9 : 0.6);
    }
    final art = crateRasters.of(
      opened
          ? CrateArt.open
          : switch (tier) {
              CrateTier.spark => CrateArt.spark,
              CrateTier.charge => CrateArt.charge,
              CrateTier.surge => CrateArt.surge,
            },
    );
    if (art != null) {
      c.drawImageRect(
        art,
        Rect.fromLTWH(0, 0, art.width.toDouble(), art.height.toDouble()),
        const Rect.fromLTRB(-1.1, -1.1, 1.1, 1.1),
        Paint()..filterQuality = FilterQuality.medium,
      );
      return;
    }
    ink.solid(SigInk.rr(-0.86, -0.2, 1.72, 1.06, 0.14), body, outline: 0.07);
    for (final x in const [-0.56, 0.56]) {
      c.drawRect(
        Rect.fromLTWH(x - 0.07, -0.2, 0.14, 1.06),
        Paint()..color = SigInk.mix(body, p.groove, 0.35),
      );
    }
    final emblem = SigIcons.bolt(0.42).shift(const Offset(0, 0.33));
    ink.solid(emblem, opened ? p.core : p.coin, outline: 0.05);
    final lid = SigInk.rr(-0.94, -0.5, 1.88, 0.36, 0.12);
    if (opened) {
      c
        ..save()
        ..translate(0.02, -0.17)
        ..rotate(-0.2);
      ink.solid(lid, SigInk.mix(body, p.core, 0.2), outline: 0.07);
      c.restore();
      ink.glow(const Offset(0, -0.3), 0.7, p.core, 0.8);
    } else {
      ink
        ..solid(lid, SigInk.mix(body, p.core, 0.2), outline: 0.07)
        ..streak(const Offset(-0.7, -0.4), const Offset(-0.3, -0.4));
    }
  }

  /// The icon of what an event counts.
  static void metric(Canvas c, SignaturePalette p, EventMetric metric) {
    switch (metric) {
      case EventMetric.reactorCharge:
        reactor(c, p);
      case EventMetric.levelsWon:
        _circuit(c, p);
      case EventMetric.coinsEarned:
        SigIcons.coin(c, p);
      case EventMetric.perfectWins:
        SigIcons.star(c, p);
      case EventMetric.newLevels:
        _flag(c, p);
    }
  }

  /// A corner circuit trace between two terminals.
  static void _circuit(Canvas c, SignaturePalette p) {
    final ink = SigInk(c, p);
    final energy = p.energyOf(0);
    ink
      ..solid(SigInk.rr(-0.9, -0.9, 1.8, 1.8, 0.32), p.accent)
      ..glow(Offset.zero, 0.8, energy, 0.4);
    c.drawPath(
      Path()
        ..moveTo(-0.5, 0.5)
        ..lineTo(-0.5, -0.1)
        ..quadraticBezierTo(-0.5, -0.5, -0.1, -0.5)
        ..lineTo(0.5, -0.5),
      ink.line(p.core, 0.22),
    );
    for (final o in const [Offset(-0.5, 0.5), Offset(0.5, -0.5)]) {
      c.drawCircle(o, 0.2, Paint()..color = p.coin);
    }
  }

  /// A sector pennant on a pole.
  static void _flag(Canvas c, SignaturePalette p) {
    final ink = SigInk(c, p);
    ink
      ..solid(SigInk.rr(-0.62, -0.9, 0.16, 1.8, 0.06), p.surfaceEdge)
      ..solid(
        SigInk.poly(const [
          Offset(-0.46, -0.86),
          Offset(0.86, -0.5),
          Offset(-0.46, -0.08),
        ]),
        p.success,
      );
    c.drawPath(
      SigIcons.bolt(0.3).shift(const Offset(-0.02, -0.48)),
      Paint()..color = p.core,
    );
  }
}
