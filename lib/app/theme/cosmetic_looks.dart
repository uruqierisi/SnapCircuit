import 'package:flutter/painting.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/game/cosmetics/cosmetic_catalog.dart';
import 'package:snap_circuit/game/cosmetics/cosmetics_state.dart';

/// How a profile frame ring is drawn.
enum FramePattern { solid, dashed, dotted, double, notched }

/// A profile frame: a two-tone ring with a pattern.
typedef FrameLook = ({Color a, Color b, FramePattern pattern});

/// CIRCUIT COMPLETE particle styles.
enum VictoryStyle { classic, storm, confetti, rings, stars }

/// Board materials of one board theme, per brightness.
typedef BoardMaterials = ({
  Color tray,
  Color trayRim,
  Color slot,
  Color tileFace,
  Color tileWall,
  Color tileGroove,
  Color inlay,
});

/// The colours of every cosmetic (Phase 17.9, D-073). The only place
/// cosmetic colour values live (design tokens rule). Every look keeps the
/// board's accessibility rules (`cosmetic_looks_test.dart`): idle
/// conductors contrast with their faces, the six channel colours stay
/// distinct and paired with their shapes, and text keeps WCAG AA.
abstract final class CosmeticLooks {
  /// [base] restyled by everything [state] has equipped.
  static SignaturePalette palette(SignaturePalette base, CosmeticsState state) {
    var p = base;
    if (state.equippedIn(CosmeticCategory.board) case final id?) {
      p = board(p, id);
    }
    if (state.equippedIn(CosmeticCategory.world) case final id?) {
      p = world(p, id);
    }
    if (state.equippedIn(CosmeticCategory.palette) case final id?) {
      p = energy(p, id);
    }
    return p;
  }

  /// Applies board theme [id] (tile and tray material).
  static SignaturePalette board(SignaturePalette p, String id) {
    final m = _boards[id]?[p.dark ? 1 : 0];
    if (m == null) return p;
    return p.restyled(
      tray: m.tray,
      trayRim: m.trayRim,
      slot: m.slot,
      tileFace: m.tileFace,
      tileWall: m.tileWall,
      tileGroove: m.tileGroove,
      inlay: m.inlay,
    );
  }

  /// Applies energy palette [id]: the same six accessible channel colours
  /// in a new order (so the first channel, the one most boards use, takes
  /// the palette's colour) and a tinted white-hot core.
  static SignaturePalette energy(SignaturePalette p, String id) {
    final look = _energies[id];
    if (look == null) return p;
    final (order, core) = look;
    return p.restyled(
      energy: [for (final i in order) p.energy[i]],
      energyBody: [for (final i in order) p.energyBody[i]],
      core: core,
    );
  }

  /// Applies world skin [id]: tray and rim in the world's hue, and a
  /// faint backdrop tint.
  static SignaturePalette world(SignaturePalette p, String id) {
    final item = CosmeticCatalog.byId(id);
    final w = item?.world;
    if (w == null) return p;
    final hue = worldHue(w);
    Color hsv(double s, double v) => HSVColor.fromAHSV(1, hue, s, v).toColor();
    Color tint(Color c) => Color.lerp(c, hsv(0.6, p.dark ? 0.5 : 0.9), 0.06)!;
    return p.restyled(
      tray: hsv(0.62, p.dark ? 0.2 : 0.3),
      trayRim: hsv(0.55, p.dark ? 0.42 : 0.52),
      slot: hsv(0.7, p.dark ? 0.08 : 0.16),
      backgroundTop: tint(p.backgroundTop),
      backgroundBottom: tint(p.backgroundBottom),
    );
  }

  /// Hue (degrees) of world [w]'s skin, after its device's material.
  static double worldHue(int w) => _worldHues[w % _worldHues.length];

  /// Accent of world skin [w] for previews and emblems.
  static Color worldAccent(int w, {required bool dark}) =>
      HSVColor.fromAHSV(1, worldHue(w), 0.7, dark ? 0.95 : 0.8).toColor();

  /// The ring of profile frame [id]; null for the default (no frame).
  static FrameLook? frame(String? id) => id == null ? null : _frames[id];

  /// The victory style and colours of effect [id] (null: classic).
  static (VictoryStyle, List<Color>) victory(String? id, SignaturePalette p) =>
      switch (id) {
        'victory.storm' => (VictoryStyle.storm, _storm),
        'victory.confetti' => (VictoryStyle.confetti, _confetti),
        'victory.rings' => (VictoryStyle.rings, [p.energyOf(0), p.energyOf(1)]),
        'victory.stars' => (VictoryStyle.stars, _stars),
        _ => (VictoryStyle.classic, [p.gold]),
      };

  static const List<Color> _storm = [
    Color(0xFFBFE9FF),
    Color(0xFF6FC8FF),
    Color(0xFFFFFFFF),
  ];
  static const List<Color> _confetti = [
    Color(0xFFFFC21F),
    Color(0xFF2ED3FF),
    Color(0xFFFF4FC0),
    Color(0xFF6CF04A),
    Color(0xFFB59BFF),
  ];
  static const List<Color> _stars = [
    Color(0xFFFFE27A),
    Color(0xFFFFC21F),
    Color(0xFFFFF6D6),
  ];

  static const List<double> _worldHues = [
    205, 28, 160, 265, 320, 190, 12, 48, 285, 35, //
    175, 140, 230, 215, 5, 350, 95, 300, 250, 45,
  ];

  // Channel order (indices into the base energy set) and core tint.
  static const Map<String, (List<int>, Color)> _energies = {
    'palette.ember': ([5, 1, 0, 3, 4, 2], Color(0xFFFFEDE6)),
    'palette.lime': ([2, 0, 3, 1, 4, 5], Color(0xFFF3FFE9)),
    'palette.orchid': ([3, 4, 0, 1, 2, 5], Color(0xFFFFEAF8)),
    'palette.violet': ([4, 0, 3, 2, 1, 5], Color(0xFFF1ECFF)),
    'palette.sunset': ([1, 5, 3, 4, 0, 2], Color(0xFFFFF1DE)),
    'palette.glacier': ([0, 4, 2, 3, 1, 5], Color(0xFFE6FAFF)),
    'palette.solar': ([1, 2, 5, 0, 3, 4], Color(0xFFFFF6D2)),
    'palette.mint': ([2, 0, 4, 1, 5, 3], Color(0xFFE6FFF4)),
  };

  static const Map<String, FrameLook> _frames = {
    'frame.copper': (
      a: Color(0xFFE08A4A),
      b: Color(0xFF8A4318),
      pattern: FramePattern.solid,
    ),
    'frame.silver': (
      a: Color(0xFFE6EBF2),
      b: Color(0xFF8D97A8),
      pattern: FramePattern.dashed,
    ),
    'frame.gold': (
      a: Color(0xFFFFE07A),
      b: Color(0xFFC78A00),
      pattern: FramePattern.double,
    ),
    'frame.ruby': (
      a: Color(0xFFFF5A73),
      b: Color(0xFF9E0F2A),
      pattern: FramePattern.notched,
    ),
    'frame.emerald': (
      a: Color(0xFF3FE08E),
      b: Color(0xFF0B7A45),
      pattern: FramePattern.dotted,
    ),
    'frame.sapphire': (
      a: Color(0xFF5AA2FF),
      b: Color(0xFF1240A8),
      pattern: FramePattern.double,
    ),
    'frame.ceramic': (
      a: Color(0xFFFFFFFF),
      b: Color(0xFFC9CED8),
      pattern: FramePattern.notched,
    ),
    'frame.carbon': (
      a: Color(0xFF5A5D66),
      b: Color(0xFF16171B),
      pattern: FramePattern.dashed,
    ),
    'frame.blueprint': (
      a: Color(0xFFA9C8F2),
      b: Color(0xFF0D3B78),
      pattern: FramePattern.dotted,
    ),
    'frame.chrome': (
      a: Color(0xFFB8C6FF),
      b: Color(0xFF1B2950),
      pattern: FramePattern.solid,
    ),
  };

  // [light, dark] materials per board theme.
  static const Map<String, List<BoardMaterials>> _boards = {
    'board.steel': [
      (
        tray: Color(0xFF263447),
        trayRim: Color(0xFF55667E),
        slot: Color(0xFF151D28),
        tileFace: Color(0xFFF1F3F6),
        tileWall: Color(0xFFA9B1BC),
        tileGroove: Color(0xFFD9DEE4),
        inlay: Color(0xFF2A3340),
      ),
      (
        tray: Color(0xFF17202C),
        trayRim: Color(0xFF3E4C60),
        slot: Color(0xFF070A0F),
        tileFace: Color(0xFF2B3440),
        tileWall: Color(0xFF151A21),
        tileGroove: Color(0xFF222A34),
        inlay: Color(0xFFB4BECB),
      ),
    ],
    'board.walnut': [
      (
        tray: Color(0xFF4A2C17),
        trayRim: Color(0xFF7D532F),
        slot: Color(0xFF2A180B),
        tileFace: Color(0xFFFBF6EE),
        tileWall: Color(0xFFCDB79A),
        tileGroove: Color(0xFFEADFCC),
        inlay: Color(0xFF3E2A1C),
      ),
      (
        tray: Color(0xFF2E1B0E),
        trayRim: Color(0xFF5E3D22),
        slot: Color(0xFF140C05),
        tileFace: Color(0xFF3A2A1E),
        tileWall: Color(0xFF1E140D),
        tileGroove: Color(0xFF2C1F15),
        inlay: Color(0xFFD8C3A5),
      ),
    ],
    'board.blueprint': [
      (
        tray: Color(0xFF0D3B78),
        trayRim: Color(0xFF2F67B0),
        slot: Color(0xFF082A57),
        tileFace: Color(0xFFEEF5FF),
        tileWall: Color(0xFFA7C1E6),
        tileGroove: Color(0xFFD3E3F8),
        inlay: Color(0xFF123E7A),
      ),
      (
        tray: Color(0xFF0A2752),
        trayRim: Color(0xFF2A5A9E),
        slot: Color(0xFF041633),
        tileFace: Color(0xFF253A55),
        tileWall: Color(0xFF111D2E),
        tileGroove: Color(0xFF1B2B40),
        inlay: Color(0xFFA9C8F2),
      ),
    ],
    'board.porcelain': [
      (
        tray: Color(0xFF3A4766),
        trayRim: Color(0xFF7D8AAE),
        slot: Color(0xFF242E47),
        tileFace: Color(0xFFFFFFFF),
        tileWall: Color(0xFFC9CED8),
        tileGroove: Color(0xFFEEF0F4),
        inlay: Color(0xFF2B3245),
      ),
      (
        tray: Color(0xFF242C42),
        trayRim: Color(0xFF56628A),
        slot: Color(0xFF12172A),
        tileFace: Color(0xFF353D52),
        tileWall: Color(0xFF1C2130),
        tileGroove: Color(0xFF2A3142),
        inlay: Color(0xFFD5DAE5),
      ),
    ],
    'board.carbon': [
      (
        tray: Color(0xFF1C2433),
        trayRim: Color(0xFF465166),
        slot: Color(0xFF0C1018),
        tileFace: Color(0xFFECEDF0),
        tileWall: Color(0xFFA3A5AD),
        tileGroove: Color(0xFFD4D6DC),
        inlay: Color(0xFF25262C),
      ),
      (
        tray: Color(0xFF10151F),
        trayRim: Color(0xFF353E50),
        slot: Color(0xFF05070B),
        tileFace: Color(0xFF26282E),
        tileWall: Color(0xFF111114),
        tileGroove: Color(0xFF1C1D22),
        inlay: Color(0xFFBFC1C9),
      ),
    ],
    'board.brass': [
      (
        tray: Color(0xFF4A3410),
        trayRim: Color(0xFF8A6A2A),
        slot: Color(0xFF2C1F08),
        tileFace: Color(0xFFFFF9EA),
        tileWall: Color(0xFFD9C08A),
        tileGroove: Color(0xFFF0E3C2),
        inlay: Color(0xFF3D2C10),
      ),
      (
        tray: Color(0xFF2E2109),
        trayRim: Color(0xFF7A5C22),
        slot: Color(0xFF140E04),
        tileFace: Color(0xFF3D3218),
        tileWall: Color(0xFF1F190A),
        tileGroove: Color(0xFF2E2612),
        inlay: Color(0xFFE6CF95),
      ),
    ],
  };
}
