import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

/// Colour roles shared by the three Phase 5.2 art-direction concepts
/// (design lab only, D-052). Each concept fills the same roles with its own
/// material language, so the lab can render any concept with real level
/// geometry.
@immutable
class ConceptPalette {
  const ConceptPalette({
    required this.backgroundTop,
    required this.backgroundBottom,
    required this.tray,
    required this.trayEdge,
    required this.trayHighlight,
    required this.empty,
    required this.emptyEdge,
    required this.tileBodies,
    required this.tileEdge,
    required this.tileHighlight,
    required this.groove,
    required this.conductorIdle,
    required this.conductorHot,
    required this.channels,
    required this.locked,
    required this.lockedMark,
    required this.text,
    required this.textMuted,
    required this.panel,
    required this.panelEdge,
    required this.readout,
    required this.readoutText,
    required this.accent,
    required this.onAccent,
    required this.danger,
    required this.reward,
    required this.success,
    required this.housing,
    required this.housingShade,
    required this.glassOff,
    required this.shadow,
    required this.scrim,
  });

  /// Screen backdrop gradient.
  final Color backgroundTop;
  final Color backgroundBottom;

  /// The board tray (frame) and its rim light.
  final Color tray;
  final Color trayEdge;
  final Color trayHighlight;

  /// Empty slot fill and rim.
  final Color empty;
  final Color emptyEdge;

  /// Tile body colours. How a concept uses them differs: anodised bodies
  /// chosen by position (A), glass tints (B), unpowered body (C, first entry).
  final List<Color> tileBodies;
  final Color tileEdge;
  final Color tileHighlight;

  /// Recessed track behind a conductor.
  final Color groove;

  /// Conductor without power, and the white-hot core of a powered one.
  final Color conductorIdle;
  final Color conductorHot;

  /// One colour per circuit channel, in channel order.
  final List<Color> channels;

  /// Locked tile body and its marking.
  final Color locked;
  final Color lockedMark;

  final Color text;
  final Color textMuted;

  /// HUD panel surface and border.
  final Color panel;
  final Color panelEdge;

  /// Recessed numeric readout (moves) and its digits.
  final Color readout;
  final Color readoutText;

  /// Primary action colour and its foreground.
  final Color accent;
  final Color onAccent;

  final Color danger;
  final Color reward;
  final Color success;

  /// Device housing (two tones) and unlit glass.
  final Color housing;
  final Color housingShade;
  final Color glassOff;

  final Color shadow;
  final Color scrim;

  /// The colour of channel [index] (wraps for safety).
  Color channel(int index) => channels[index % channels.length];

  /// A deterministic body colour for a tile at [row], [col].
  Color bodyAt(int row, int col) =>
      tileBodies[(row * 7 + col * 3 + row * col) % tileBodies.length];
}
