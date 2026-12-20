import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:snap_circuit/app/theme/energy/energy_tones.dart';
import 'package:snap_circuit/game/energy/energy_kind.dart';

/// Concept D "SNAP CIRCUIT Signature" colours (design lab, D-053, refined
/// in Phase 5.4, D-054).
///
/// Colour carries meaning on the board:
/// * Every unpowered tile is the same neutral module ([tileFace], [tileWall],
///   [tileGroove], [inlay] for the idle conductor), so a body colour never
///   suggests channel ownership.
/// * Power is the only thing that adds colour: a powered tile's face takes
///   its channel's [energyBody] and its trace glows in [energy] with a
///   white-hot [core] inside a dark [casing].
/// * [materials] are UI accent hues (map, menus, boosters), never tiles.
@immutable
class SignaturePalette {
  const SignaturePalette({
    required this.dark,
    required this.backgroundTop,
    required this.backgroundBottom,
    required this.surface,
    required this.surfaceHigh,
    required this.surfaceEdge,
    required this.tray,
    required this.trayRim,
    required this.slot,
    required this.materials,
    required this.tileFace,
    required this.tileWall,
    required this.tileGroove,
    required this.lockedBody,
    required this.lockedInlay,
    required this.energyBody,
    required this.casing,
    required this.groove,
    required this.inlay,
    required this.contact,
    required this.energy,
    required this.core,
    required this.text,
    required this.textMuted,
    required this.textOnTray,
    required this.accent,
    required this.onAccent,
    required this.gold,
    required this.coin,
    required this.coinShade,
    required this.heart,
    required this.heartShade,
    required this.danger,
    required this.warning,
    required this.success,
    required this.hint,
    required this.shell,
    required this.shellShade,
    required this.glassOff,
    required this.shadow,
    required this.scrim,
    this.energyKinds,
    this.energyCore,
  });

  final bool dark;
  final Color backgroundTop;
  final Color backgroundBottom;

  /// HUD and panel surfaces.
  final Color surface;
  final Color surfaceHigh;
  final Color surfaceEdge;

  /// The board tray, its rim light and empty slots.
  final Color tray;
  final Color trayRim;
  final Color slot;

  /// UI accent hues: blue, orange, violet, green, gold, red. Never tiles.
  final List<Color> materials;

  /// The unpowered tile module: face, side wall, conductor recess.
  final Color tileFace;
  final Color tileWall;
  final Color tileGroove;

  /// Locked tile face and its conductor (steel, clearly not a playable
  /// module even without colour: it also carries corner bolts).
  final Color lockedBody;
  final Color lockedInlay;

  /// Powered tile face per channel (deep, saturated).
  final List<Color> energyBody;

  /// Dark casing around a lit conductor.
  final Color casing;

  /// Deepest navy (shadows of the tray), the idle conductor and the
  /// connector contacts.
  final Color groove;
  final Color inlay;
  final Color contact;

  /// Emitted light per channel, in channel order.
  final List<Color> energy;

  /// White-hot conductor core.
  final Color core;

  final Color text;
  final Color textMuted;
  final Color textOnTray;
  final Color accent;
  final Color onAccent;
  final Color gold;
  final Color coin;
  final Color coinShade;
  final Color heart;
  final Color heartShade;
  final Color danger;
  final Color warning;
  final Color success;
  final Color hint;

  /// Device shells and unlit glass.
  final Color shell;
  final Color shellShade;
  final Color glassOff;

  final Color shadow;
  final Color scrim;

  /// The energy identity each channel shows on this level (Phase 18E);
  /// null outside a level, where channels keep the default colours.
  final List<EnergyKind>? energyKinds;

  /// Per-channel inner conductor highlight; null: [core] for all.
  final List<Color>? energyCore;

  Color energyOf(int channel) => energy[channel % energy.length];

  /// The identity of [channel], if this palette carries a level's.
  EnergyKind? kindOf(int channel) {
    final kinds = energyKinds;
    return kinds == null || kinds.isEmpty
        ? null
        : kinds[channel % kinds.length];
  }

  /// The inner highlight of [channel]'s conductor.
  Color coreOf(int channel) {
    final cores = energyCore;
    return cores == null || cores.isEmpty
        ? core
        : cores[channel % cores.length];
  }

  /// This palette showing [kinds] on channels `0, 1, 2…` (Phase 18E):
  /// light, powered face and inner highlight per identity, tuned for
  /// this theme. Everything else is unchanged.
  SignaturePalette withEnergy(List<EnergyKind> kinds) {
    if (kinds.isEmpty) return this;
    final tones = [for (final k in kinds) EnergyTones.of(k, dark: dark)];
    return restyled(
      energy: [for (final t in tones) t.light],
      energyBody: [for (final t in tones) t.body],
      energyCore: [for (final t in tones) t.core],
      energyKinds: List.unmodifiable(kinds),
    );
  }

  Color energyBodyOf(int channel) => energyBody[channel % energyBody.length];

  /// A copy with the parts a cosmetic look may restyle (Phase 17.9,
  /// D-073): board materials, energy order and backdrop. Text, surfaces,
  /// accents and status colours never change.
  SignaturePalette restyled({
    Color? backgroundTop,
    Color? backgroundBottom,
    Color? tray,
    Color? trayRim,
    Color? slot,
    Color? tileFace,
    Color? tileWall,
    Color? tileGroove,
    Color? inlay,
    List<Color>? energy,
    List<Color>? energyBody,
    Color? core,
    List<Color>? energyCore,
    List<EnergyKind>? energyKinds,
  }) => SignaturePalette(
    dark: dark,
    backgroundTop: backgroundTop ?? this.backgroundTop,
    backgroundBottom: backgroundBottom ?? this.backgroundBottom,
    surface: surface,
    surfaceHigh: surfaceHigh,
    surfaceEdge: surfaceEdge,
    tray: tray ?? this.tray,
    trayRim: trayRim ?? this.trayRim,
    slot: slot ?? this.slot,
    materials: materials,
    tileFace: tileFace ?? this.tileFace,
    tileWall: tileWall ?? this.tileWall,
    tileGroove: tileGroove ?? this.tileGroove,
    lockedBody: lockedBody,
    lockedInlay: lockedInlay,
    energyBody: energyBody ?? this.energyBody,
    casing: casing,
    groove: groove,
    inlay: inlay ?? this.inlay,
    contact: contact,
    energy: energy ?? this.energy,
    core: core ?? this.core,
    text: text,
    textMuted: textMuted,
    textOnTray: textOnTray,
    accent: accent,
    onAccent: onAccent,
    gold: gold,
    coin: coin,
    coinShade: coinShade,
    heart: heart,
    heartShade: heartShade,
    danger: danger,
    warning: warning,
    success: success,
    hint: hint,
    shell: shell,
    shellShade: shellShade,
    glassOff: glassOff,
    shadow: shadow,
    scrim: scrim,
    energyKinds: energyKinds ?? this.energyKinds,
    energyCore: energyCore ?? this.energyCore,
  );

  /// The palette for a resolved theme brightness.
  static SignaturePalette forBrightness(Brightness b) =>
      b == Brightness.dark ? darkMode : light;

  static const SignaturePalette light = SignaturePalette(
    dark: false,
    backgroundTop: Color(0xFFEEF3FA),
    backgroundBottom: Color(0xFFD7E2F3),
    surface: Color(0xFFFFFFFF),
    surfaceHigh: Color(0xFFF4F6FA),
    surfaceEdge: Color(0xFFD3DAE6),
    tray: Color(0xFF172140),
    trayRim: Color(0xFF34436F),
    slot: Color(0xFF0F1730),
    materials: [
      Color(0xFF1E5EE6),
      Color(0xFFF0661A),
      Color(0xFF7B43E8),
      Color(0xFF16A35A),
      Color(0xFFE6A512),
      Color(0xFFDD3348),
    ],
    tileFace: Color(0xFFF7F9FC),
    tileWall: Color(0xFFB9C3D6),
    tileGroove: Color(0xFFDCE2EC),
    lockedBody: Color(0xFF4B5468),
    lockedInlay: Color(0xFFDDE3EE),
    energyBody: [
      Color(0xFF0B6FE0),
      Color(0xFFD96A00),
      Color(0xFF0E9440),
      Color(0xFFC4167A),
      Color(0xFF7444E0),
      Color(0xFFD2381F),
    ],
    casing: Color(0xFF0A1330),
    groove: Color(0xFF0A0F1E),
    inlay: Color(0xFF223052),
    contact: Color(0xFFFFFFFF),
    energy: [
      Color(0xFF2ED3FF),
      Color(0xFFFFB21F),
      Color(0xFF6CF04A),
      Color(0xFFFF4FC0),
      Color(0xFFB59BFF),
      Color(0xFFFF7A5C),
    ],
    core: Color(0xFFFFFFFF),
    text: Color(0xFF10172A),
    textMuted: Color(0xFF4A5670),
    textOnTray: Color(0xFFF3F6FF),
    accent: Color(0xFF1F63E6),
    onAccent: Color(0xFFFFFFFF),
    gold: Color(0xFFFFC21F),
    coin: Color(0xFFFFC21F),
    coinShade: Color(0xFFC77C00),
    heart: Color(0xFFFF3B55),
    heartShade: Color(0xFFA30F2A),
    danger: Color(0xFFD9203B),
    warning: Color(0xFFE07A00),
    success: Color(0xFF12A055),
    hint: Color(0xFFFFC928),
    shell: Color(0xFFEEF1F7),
    shellShade: Color(0xFF7D89A3),
    glassOff: Color(0xFF3A4766),
    shadow: Color(0x40101A33),
    scrim: Color(0x99080F1E),
  );

  /// The night tone a light screen dims to on its way into a cinematic
  /// scene that stays dark in both themes (Midnight Navy, Phase 18D Part 2).
  static const Color cinematicVeil = Color(0xFF0A1226);

  static const SignaturePalette darkMode = SignaturePalette(
    dark: true,
    // Midnight Navy, the brand foundation (and the opaque logo's ground).
    backgroundTop: Color(0xFF080F1E),
    backgroundBottom: Color(0xFF0D1834),
    surface: Color(0xFF131E3A),
    surfaceHigh: Color(0xFF1B2950),
    surfaceEdge: Color(0xFF2A3A68),
    tray: Color(0xFF0A1428),
    trayRim: Color(0xFF253661),
    slot: Color(0xFF03070F),
    materials: [
      Color(0xFF2266F0),
      Color(0xFFF26A1E),
      Color(0xFF8048F0),
      Color(0xFF19AD60),
      Color(0xFFEAAA16),
      Color(0xFFE23A4F),
    ],
    tileFace: Color(0xFF223058),
    tileWall: Color(0xFF111A35),
    tileGroove: Color(0xFF18234A),
    lockedBody: Color(0xFF4E5567),
    lockedInlay: Color(0xFFC9CFDB),
    energyBody: [
      Color(0xFF0A5FD6),
      Color(0xFFC25E00),
      Color(0xFF0C8436),
      Color(0xFFC41A7C),
      Color(0xFF7A4AE6),
      Color(0xFFBD311B),
    ],
    casing: Color(0xFF040A1C),
    groove: Color(0xFF060A16),
    inlay: Color(0xFF9DABD2),
    contact: Color(0xFFFFFFFF),
    energy: [
      Color(0xFF3CDCFF),
      Color(0xFFFFB21F),
      Color(0xFF7CF552),
      Color(0xFFFF5AD0),
      Color(0xFFBBA2FF),
      Color(0xFFFF7E62),
    ],
    core: Color(0xFFFFFFFF),
    text: Color(0xFFF3F6FF),
    textMuted: Color(0xFFA3B0D2),
    textOnTray: Color(0xFFF3F6FF),
    accent: Color(0xFF1F63E6),
    onAccent: Color(0xFFFFFFFF),
    gold: Color(0xFFFFC933),
    coin: Color(0xFFFFC933),
    coinShade: Color(0xFFC77C00),
    heart: Color(0xFFFF4560),
    heartShade: Color(0xFFA30F2A),
    danger: Color(0xFFFF4D63),
    warning: Color(0xFFFFA126),
    success: Color(0xFF2BD47A),
    hint: Color(0xFFFFD447),
    shell: Color(0xFFE9EDF7),
    shellShade: Color(0xFF7B86A3),
    glassOff: Color(0xFF2A3658),
    shadow: Color(0x99000000),
    scrim: Color(0xB3050A17),
  );
}
