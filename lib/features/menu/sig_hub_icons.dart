import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:snap_circuit/app/shell/hub_tab.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/game/board/sig_device_art.dart';
import 'package:snap_circuit/shared/signature/sig_icons.dart';
import 'package:snap_circuit/shared/signature/sig_ink.dart';
import 'package:snap_circuit/shared/signature/sig_widgets.dart';

/// Bottom-bar glyphs, drawn in the board's own language: energised when
/// selected, steel when resting.
abstract final class SigHubIcons {
  static Widget of(
    SigHubTab tab,
    SignaturePalette p, {
    required bool selected,
  }) => switch (tab) {
    SigHubTab.store => store(p, selected: selected),
    SigHubTab.home => home(p, selected: selected),
    SigHubTab.levels => levels(p, selected: selected),
    SigHubTab.devices => devices(p, selected: selected),
  };

  /// Store: a coin, bright when selected.
  static Widget store(SignaturePalette p, {required bool selected}) => Opacity(
    opacity: selected ? 1 : 0.55,
    child: SigArt(size: 28, draw: (c) => SigIcons.coin(c, p)),
  );

  /// Home: the hub core with four conduits feeding it.
  static Widget home(SignaturePalette p, {required bool selected}) => SigArt(
    size: 30,
    draw: (c) {
      final ink = SigInk(c, p);
      final colour = selected ? p.energyOf(0) : p.lockedInlay;
      for (var i = 0; i < 4; i++) {
        final a = i * math.pi / 2;
        c.drawLine(
          Offset(math.cos(a) * 0.35, math.sin(a) * 0.35),
          Offset(math.cos(a) * 0.9, math.sin(a) * 0.9),
          ink.line(colour, 0.18),
        );
      }
      ink.solid(
        SigInk.rr(-0.42, -0.42, 0.84, 0.84, 0.2),
        selected ? p.energyBodyOf(0) : p.lockedBody,
        outline: 0.07,
      );
      c.drawCircle(
        Offset.zero,
        0.16,
        Paint()..color = selected ? p.core : p.lockedInlay,
      );
    },
  );

  /// Levels: three level nodes on a trace, two of them powered.
  static Widget levels(SignaturePalette p, {required bool selected}) => SigArt(
    size: 32,
    draw: (c) {
      final ink = SigInk(c, p);
      const pts = [Offset(-0.7, 0.6), Offset(0, -0.1), Offset(0.7, -0.6)];
      final lit = selected ? p.energyOf(0) : p.lockedInlay;
      c
        ..drawLine(pts[0], pts[1], ink.line(lit, 0.2))
        ..drawLine(pts[1], pts[2], ink.line(p.lockedInlay, 0.2));
      for (final (i, o) in pts.indexed) {
        ink.solid(
          SigInk.rr(o.dx - 0.26, o.dy - 0.26, 0.52, 0.52, 0.12),
          i < 2 && selected ? p.energyBodyOf(0) : p.lockedBody,
          outline: 0.06,
        );
      }
    },
  );

  /// Devices: the lamp, lit when selected.
  static Widget devices(SignaturePalette p, {required bool selected}) =>
      SigDeviceView(
        palette: p,
        size: 30,
        state: SigDeviceState(
          device: DeviceModel.lamp,
          channel: 1,
          lit: selected ? 1 : 0,
          badge: false,
        ),
      );
}
