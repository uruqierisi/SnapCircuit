import 'package:flutter/painting.dart';
import 'package:snap_circuit/game/energy/energy_kind.dart';

/// One energy identity's colours in one theme (Phase 18E).
///
/// * [light]: emitted light (conductor glow, pulses, sparks, junctions,
///   source and device reactions, HUD marks).
/// * [body]: the powered tile face behind the conductor (deep, so the
///   light reads on it in both themes).
/// * [core]: the conductor's inner highlight, tinted toward the identity
///   instead of pure white.
typedef EnergyTone = ({Color light, Color body, Color core});

/// The colour family of every [EnergyKind], per theme. The owner's
/// primaries (#168BFF, #FF9100, #20E875, #A855FF, #FF354D, #00E5FF,
/// #FFD21F, #FF3DAB) are the starting point; the light is lifted a
/// little in Dark Mode and deepened in Light Mode so it keeps contrast
/// against each theme's tray, and every body is deep enough for a white
/// core. Reactor Red is scarlet (hue about 5 degrees), clear of the
/// crimson danger red (about 352); Golden Energy is lemon (about 52),
/// clear of the warmer coin gold (about 44). Quantum Purple is lighter
/// than Electric Blue so the pair survives red-green colour blindness
/// (`energy_tones_test.dart` simulates it).
abstract final class EnergyTones {
  static EnergyTone of(EnergyKind kind, {required bool dark}) =>
      (dark ? _dark : _light)[kind.index];

  static const List<EnergyTone> _dark = [
    // Electric Blue
    (
      light: Color(0xFF2F8BFF),
      body: Color(0xFF0A55C8),
      core: Color(0xFFE4F1FF),
    ),
    // Solar Orange
    (
      light: Color(0xFFFFA126),
      body: Color(0xFFC25E00),
      core: Color(0xFFFFF1DA),
    ),
    // Plasma Green
    (
      light: Color(0xFF34F08A),
      body: Color(0xFF0B8040),
      core: Color(0xFFE2FFEE),
    ),
    // Quantum Purple
    (
      light: Color(0xFFC9A0FF),
      body: Color(0xFF7440DE),
      core: Color(0xFFF5EEFF),
    ),
    // Reactor Red
    (
      light: Color(0xFFFF4A3A),
      body: Color(0xFFB32A1E),
      core: Color(0xFFFFE6E2),
    ),
    // Cryo Cyan
    (
      light: Color(0xFF2EEBFF),
      body: Color(0xFF00839F),
      core: Color(0xFFE2FDFF),
    ),
    // Golden Energy
    (
      light: Color(0xFFFFE93D),
      body: Color(0xFF9A7E00),
      core: Color(0xFFFFFBD6),
    ),
    // Fusion Pink
    (
      light: Color(0xFFFF58BD),
      body: Color(0xFFB8176F),
      core: Color(0xFFFFE4F3),
    ),
  ];

  static const List<EnergyTone> _light = [
    // Electric Blue
    (
      light: Color(0xFF1478F5),
      body: Color(0xFF0B5FD0),
      core: Color(0xFFEAF4FF),
    ),
    // Solar Orange
    (
      light: Color(0xFFFF9300),
      body: Color(0xFFD06400),
      core: Color(0xFFFFF2DE),
    ),
    // Plasma Green
    (
      light: Color(0xFF1FE37A),
      body: Color(0xFF0C8F46),
      core: Color(0xFFE6FFF1),
    ),
    // Quantum Purple
    (
      light: Color(0xFFBF8BFF),
      body: Color(0xFF6E36D6),
      core: Color(0xFFF7F0FF),
    ),
    // Reactor Red
    (
      light: Color(0xFFF43A2C),
      body: Color(0xFFC42B1F),
      core: Color(0xFFFFE9E5),
    ),
    // Cryo Cyan
    (
      light: Color(0xFF12DFFF),
      body: Color(0xFF0090B0),
      core: Color(0xFFE6FDFF),
    ),
    // Golden Energy
    (
      light: Color(0xFFFFDF1A),
      body: Color(0xFFA68A00),
      core: Color(0xFFFFFBDC),
    ),
    // Fusion Pink
    (
      light: Color(0xFFFF42AE),
      body: Color(0xFFC4167A),
      core: Color(0xFFFFE8F5),
    ),
  ];
}
