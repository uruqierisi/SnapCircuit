import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/concept_chrome.dart';
import 'package:snap_circuit/app/theme/concepts/concept_palette.dart';
import 'package:snap_circuit/app/theme/tokens/palette.dart';
import 'package:snap_circuit/design_lab/art/art_for.dart';
import 'package:snap_circuit/design_lab/art/concept_art.dart';
import 'package:snap_circuit/design_lab/art/glyphs.dart';
import 'package:snap_circuit/design_lab/concept.dart';
import 'package:snap_circuit/game/board/channel_symbol.dart';

/// Concept-aware decorations and text for the lab's Flutter chrome.
extension LabKit on LabLook {
  ConceptPalette get p => palette;

  ConceptChrome get chrome => switch (concept) {
    ConceptId.industrial => ConceptChrome.industrial,
    ConceptId.neon => ConceptChrome.neon,
    ConceptId.modern => ConceptChrome.modern,
  };

  ConceptArt get art => artFor(this);

  /// HUD panel: machined plate (A), glass (B), soft card (C).
  BoxDecoration panel() => switch (concept) {
    ConceptId.industrial => BoxDecoration(
      borderRadius: BorderRadius.circular(chrome.panelRadius),
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          ConceptArt.mix(p.panel, p.conductorHot, dark ? 0.04 : 0.5),
          p.panel,
        ],
      ),
      border: Border.all(color: p.panelEdge, width: chrome.borderWidth),
      boxShadow: [
        BoxShadow(color: p.shadow, blurRadius: 2, offset: const Offset(0, 1)),
      ],
    ),
    ConceptId.neon => BoxDecoration(
      borderRadius: BorderRadius.circular(chrome.panelRadius),
      color: p.panel,
      border: Border.all(color: p.panelEdge, width: chrome.borderWidth),
      boxShadow: [
        BoxShadow(
          color: p.accent.withValues(alpha: dark ? 0.12 : 0.08),
          blurRadius: 18,
        ),
      ],
    ),
    ConceptId.modern => BoxDecoration(
      borderRadius: BorderRadius.circular(chrome.panelRadius),
      color: p.panel,
      boxShadow: [
        BoxShadow(color: p.shadow, blurRadius: 14, offset: const Offset(0, 4)),
      ],
    ),
  };

  /// The moves readout window.
  BoxDecoration readout() => switch (concept) {
    ConceptId.industrial => BoxDecoration(
      borderRadius: BorderRadius.circular(chrome.buttonRadius),
      color: p.readout,
      border: Border.all(color: p.trayEdge, width: 2),
    ),
    ConceptId.neon => BoxDecoration(
      borderRadius: BorderRadius.circular(chrome.buttonRadius),
      color: p.readout,
      border: Border.all(
        color: p.readoutText.withValues(alpha: 0.7),
        width: chrome.borderWidth,
      ),
      boxShadow: [
        BoxShadow(color: p.readoutText.withValues(alpha: 0.25), blurRadius: 14),
      ],
    ),
    ConceptId.modern => BoxDecoration(
      borderRadius: BorderRadius.circular(chrome.buttonRadius),
      color: p.readout,
      boxShadow: [
        BoxShadow(
          color: ConceptArt.mix(p.readout, p.trayEdge, 0.4),
          offset: const Offset(0, 3),
        ),
      ],
    ),
  };

  /// Primary call to action.
  BoxDecoration primary({Color? colour}) {
    final c = colour ?? p.accent;
    return switch (concept) {
      ConceptId.industrial => BoxDecoration(
        borderRadius: BorderRadius.circular(chrome.buttonRadius),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [ConceptArt.mix(c, p.conductorHot, 0.12), c],
        ),
        border: Border.all(color: ConceptArt.mix(c, p.trayEdge, 0.5)),
        boxShadow: [BoxShadow(color: p.shadow, offset: const Offset(0, 2))],
      ),
      ConceptId.neon => BoxDecoration(
        borderRadius: BorderRadius.circular(chrome.buttonRadius),
        color: c,
        boxShadow: [
          BoxShadow(color: c.withValues(alpha: 0.55), blurRadius: 20),
        ],
      ),
      ConceptId.modern => BoxDecoration(
        borderRadius: BorderRadius.circular(chrome.buttonRadius),
        color: c,
        boxShadow: [
          BoxShadow(
            color: ConceptArt.mix(c, p.trayEdge, 0.4),
            offset: const Offset(0, 4),
          ),
        ],
      ),
    };
  }

  /// Secondary action.
  BoxDecoration secondary() => BoxDecoration(
    borderRadius: BorderRadius.circular(chrome.buttonRadius),
    color: concept == ConceptId.neon ? Palette.transparent : p.panel,
    border: Border.all(
      color: concept == ConceptId.neon
          ? p.accent.withValues(alpha: 0.6)
          : p.panelEdge,
      width: concept == ConceptId.modern ? 1.5 : chrome.borderWidth,
    ),
  );

  /// Result card surface.
  BoxDecoration card() => switch (concept) {
    ConceptId.industrial => BoxDecoration(
      borderRadius: BorderRadius.circular(chrome.cardRadius),
      color: p.panel,
      border: Border.all(color: p.panelEdge, width: 1.5),
      boxShadow: [
        BoxShadow(color: p.shadow, blurRadius: 24, offset: const Offset(0, 8)),
      ],
    ),
    ConceptId.neon => BoxDecoration(
      borderRadius: BorderRadius.circular(chrome.cardRadius),
      color: dark ? p.tray.withValues(alpha: 0.94) : p.tray,
      border: Border.all(color: p.trayEdge, width: 1.2),
      boxShadow: [
        BoxShadow(color: p.accent.withValues(alpha: 0.18), blurRadius: 32),
      ],
    ),
    ConceptId.modern => BoxDecoration(
      borderRadius: BorderRadius.circular(chrome.cardRadius),
      color: p.panel,
      boxShadow: [
        BoxShadow(color: p.shadow, blurRadius: 30, offset: const Offset(0, 10)),
      ],
    ),
  };

  /// A display style in [colour], with a bloom in the neon concept.
  TextStyle glowing(TextStyle base, Color colour) => base.copyWith(
    color: colour,
    shadows: chrome.glowNumerals && dark
        ? [Shadow(color: colour.withValues(alpha: 0.8), blurRadius: 14)]
        : null,
  );

  TextStyle labelStyle([Color? colour]) =>
      chrome.label.copyWith(color: colour ?? p.textMuted);
}

/// A glyph painted in a concept's material.
class GlyphView extends StatelessWidget {
  const GlyphView({
    required this.look,
    required this.parts,
    required this.size,
    required this.tint,
    this.emphasis = true,
    super.key,
  });

  final LabLook look;
  final List<GlyphPart> parts;
  final double size;
  final Color tint;
  final bool emphasis;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(painter: _GlyphPainter(look, parts, tint, emphasis)),
  );
}

class _GlyphPainter extends CustomPainter {
  _GlyphPainter(this.look, this.parts, this.tint, this.emphasis);

  final LabLook look;
  final List<GlyphPart> parts;
  final Color tint;
  final bool emphasis;

  @override
  void paint(Canvas canvas, Size size) => look.art.paintGlyph(
    canvas,
    size.center(Offset.zero),
    size.shortestSide,
    parts,
    tint: tint,
    emphasis: emphasis,
  );

  @override
  bool shouldRepaint(_GlyphPainter old) =>
      old.look != look || old.tint != tint || old.emphasis != emphasis;
}

/// A device in a concept's material, outside the board.
class DeviceView extends StatelessWidget {
  const DeviceView({
    required this.look,
    required this.device,
    required this.mood,
    required this.size,
    this.channel = 0,
    this.badge = false,
    this.time = 0,
    super.key,
  });

  final LabLook look;
  final LabDevice device;
  final DeviceMood mood;
  final double size;
  final int channel;
  final bool badge;
  final double time;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(
      painter: _DevicePainter(
        look,
        DeviceLook(
          device: device,
          channel: look.palette.channel(channel),
          symbol: ChannelSymbol.forChannel(channel),
          mood: mood,
          time: time,
          showBadge: badge,
        ),
      ),
    ),
  );
}

class _DevicePainter extends CustomPainter {
  _DevicePainter(this.look, this.device);

  final LabLook look;
  final DeviceLook device;

  @override
  void paint(Canvas canvas, Size size) => look.art.paintDevice(
    canvas,
    size.center(Offset.zero),
    size.shortestSide * 0.86,
    device,
  );

  @override
  bool shouldRepaint(_DevicePainter old) =>
      old.look != look ||
      old.device.mood != device.mood ||
      old.device.time != device.time;
}
