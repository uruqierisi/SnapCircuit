import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

/// Colours of the Home hub's power laboratory (owner update, D-060): an
/// original SNAP CIRCUIT environment that echoes the approved app icon
/// (cobalt and white tiles, orange machinery, cyan current on navy).
///
/// Light is the lab by day: a saturated cobalt hall under a bright sky.
/// Dark is the same lab at night: deep navy and indigo, the city lit up,
/// the current glowing harder. Neither is a white page.
@immutable
class LabPalette {
  const LabPalette({
    required this.skyTop,
    required this.skyBottom,
    required this.skyline,
    required this.skylineLit,
    required this.star,
    required this.wallTop,
    required this.wallBottom,
    required this.wallPanel,
    required this.wallSeam,
    required this.frame,
    required this.frameLight,
    required this.floorNear,
    required this.floorFar,
    required this.floorLine,
    required this.metal,
    required this.metalLight,
    required this.metalDark,
    required this.machine,
    required this.machineShade,
    required this.tileBlue,
    required this.tileWhite,
    required this.current,
    required this.currentHot,
    required this.plasma,
    required this.glass,
    required this.lampOn,
    required this.lampOff,
    required this.robotBody,
    required this.robotShade,
    required this.robotFace,
    required this.glowStrength,
  });

  final Color skyTop;
  final Color skyBottom;

  /// City silhouette behind the big window, and its lit windows.
  final Color skyline;
  final Color skylineLit;
  final Color star;

  /// The hall's back wall, its panels and the seams between them.
  final Color wallTop;
  final Color wallBottom;
  final Color wallPanel;
  final Color wallSeam;

  /// Window frame and the bright edge that catches the light.
  final Color frame;
  final Color frameLight;
  final Color floorNear;
  final Color floorFar;
  final Color floorLine;

  /// Steel for pipes, pedestals and the reactor housing.
  final Color metal;
  final Color metalLight;
  final Color metalDark;

  /// Orange machinery (generators, the maintenance robot's arm).
  final Color machine;
  final Color machineShade;

  /// The cobalt and white of the game's circuit tiles, used as cladding.
  final Color tileBlue;
  final Color tileWhite;

  /// Electric current: the glow and its white-hot centre.
  final Color current;
  final Color currentHot;

  /// The reactor's plasma accent (a second hue inside the core).
  final Color plasma;
  final Color glass;
  final Color lampOn;
  final Color lampOff;
  final Color robotBody;
  final Color robotShade;
  final Color robotFace;

  /// How strongly glows show (night glows more than day).
  final double glowStrength;

  static const LabPalette day = LabPalette(
    skyTop: Color(0xFF3FA9FF),
    skyBottom: Color(0xFFB4E6FF),
    skyline: Color(0xFF2B5FC9),
    skylineLit: Color(0xFFFFE07A),
    star: Color(0x00FFFFFF),
    wallTop: Color(0xFF1F4FD8),
    wallBottom: Color(0xFF173FB4),
    wallPanel: Color(0xFF2A5EEA),
    wallSeam: Color(0xFF12318F),
    frame: Color(0xFF0E1F5C),
    frameLight: Color(0xFF6FA2FF),
    floorNear: Color(0xFF0F2A7A),
    floorFar: Color(0xFF1A3FA6),
    floorLine: Color(0xFF3F7BFF),
    metal: Color(0xFF9FB2D6),
    metalLight: Color(0xFFE9F0FF),
    metalDark: Color(0xFF41527E),
    machine: Color(0xFFFF7A1A),
    machineShade: Color(0xFFC24E05),
    tileBlue: Color(0xFF2266F0),
    tileWhite: Color(0xFFF2F5FB),
    current: Color(0xFF2ED3FF),
    currentHot: Color(0xFFFFFFFF),
    plasma: Color(0xFF7B5CFF),
    glass: Color(0xFFBFEFFF),
    lampOn: Color(0xFF6CF04A),
    lampOff: Color(0xFF203070),
    robotBody: Color(0xFFF4F7FD),
    robotShade: Color(0xFFAAB8D6),
    robotFace: Color(0xFF0A1330),
    glowStrength: 0.75,
  );

  static const LabPalette night = LabPalette(
    skyTop: Color(0xFF050A1E),
    skyBottom: Color(0xFF231457),
    skyline: Color(0xFF0D1638),
    skylineLit: Color(0xFFFFC94A),
    star: Color(0xFFDDE6FF),
    wallTop: Color(0xFF0B1434),
    wallBottom: Color(0xFF101C4A),
    wallPanel: Color(0xFF15245C),
    wallSeam: Color(0xFF060B22),
    frame: Color(0xFF04081A),
    frameLight: Color(0xFF3354B8),
    floorNear: Color(0xFF0A1436),
    floorFar: Color(0xFF13205A),
    floorLine: Color(0xFF1E3C9E),
    metal: Color(0xFF5B6C99),
    metalLight: Color(0xFFAEBFE8),
    metalDark: Color(0xFF1E2848),
    machine: Color(0xFFFF7A1A),
    machineShade: Color(0xFFA94204),
    tileBlue: Color(0xFF2266F0),
    tileWhite: Color(0xFFDCE4F5),
    current: Color(0xFF2ED3FF),
    currentHot: Color(0xFFFFFFFF),
    plasma: Color(0xFFB25CFF),
    glass: Color(0xFF8FDCFF),
    lampOn: Color(0xFF6CF04A),
    lampOff: Color(0xFF16204A),
    robotBody: Color(0xFFE4EAF7),
    robotShade: Color(0xFF8391B3),
    robotFace: Color(0xFF050A1E),
    glowStrength: 1,
  );

  static LabPalette of({required bool dark}) => dark ? night : day;
}
