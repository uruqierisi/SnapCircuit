import 'dart:ui';

import 'package:snap_circuit/app/theme/art_tones.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/game/board/board_scene.dart';
import 'package:snap_circuit/game/board/sig_board_painter.dart';
import 'package:snap_circuit/game/board/sig_board_static.dart';
import 'package:snap_circuit/game/board/sig_energy.dart';
import 'package:snap_circuit/game/board/sig_energy_motion.dart';
import 'package:snap_circuit/game/board/sig_layout.dart';
import 'package:snap_circuit/game/board/sig_pulses.dart';
import 'package:snap_circuit/game/board/sig_tile_art.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';

/// The moving light of the board (split from [SigBoardPainter] in Phase
/// 18F): the victory surge, the tier waves, the energy front and the
/// travelling pulses. Every effect follows the engine's real flow.
final class SigBoardLight {
  SigBoardLight(this.p, this.tiles);

  final SignaturePalette p;
  final SigTileArt tiles;
  final SigPulses _pulses = SigPulses();

  /// The victory surge: a bright wave that runs once along the circuit in
  /// flow order, then the circuit stays fully lit.
  void surge(
    Canvas canvas,
    BoardScene scene,
    SigFrame f,
    GridPosition pos,
    Rect r,
    double angle,
    TileType type,
    Color colour,
    SigFlow flow,
  ) {
    final at = f.celebrateAt;
    if (at == null || flow.off != null) return;
    final depth = scene.analysis.flowDepthAt(pos) ?? 0;
    final d = (f.now - at - depth * SigBoardStatic.surgeStepOf(scene)).abs();
    final flash = (1 - d / SigBoardStatic.surgeHalf).clamp(0.0, 1.0);
    if (flash <= 0) return;
    SigTileArt.blit(
      canvas,
      tiles.trackLit(type, colour, r.width),
      r,
      angle: angle,
      opacity: flash * 0.75,
      paint: Paint()..blendMode = BlendMode.plus,
    );
  }

  /// Phase 18F tier 3/4: the crest of a multi-device (or completing)
  /// wave runs once over the tiles the move lit, in flow order.
  void wave(
    Canvas canvas,
    BoardScene scene,
    SigEnergy energy,
    SigFrame f,
    GridPosition pos,
    Rect r,
    double angle,
    TileType type,
    Color colour,
  ) {
    for (final w in energy.waves) {
      if (!w.complete && !w.cells.contains(pos)) continue;
      final depth = scene.analysis.flowDepthAt(pos) ?? 0;
      final d = (f.now - w.at - depth * SigEnergy.step - 0.08).abs();
      final flash = (1 - d / 0.16).clamp(0.0, 1.0);
      if (flash <= 0) continue;
      // A white-hot crest (Phase 18F.1 §12.1): the conduit's own colour
      // added on itself only brightened it; the hotter core reads as a
      // front travelling through the lit circuit.
      SigTileArt.blit(
        canvas,
        tiles.trackLit(type, _hot(colour), r.width),
        r,
        angle: angle,
        opacity: flash * (w.complete ? 0.6 : 0.7),
        paint: Paint()..blendMode = BlendMode.plus,
      );
    }
  }

  static Color _hot(Color c) => Color.lerp(c, ArtTones.eyeCore, crestHeat) ?? c;

  /// How far the wave crest is lifted toward white.
  static const double crestHeat = 0.55;

  /// Phase 18F: the energy front. While a tile switches on, a bright
  /// head runs along its real legs (around corners, out of junctions,
  /// meeting on loops), so the light visibly travels from the source.
  void front(
    Canvas canvas,
    SigLayout l,
    BoardScene scene,
    SigEnergy energy,
    SigFrame f,
  ) {
    _pulses.sync(scene, l);
    final step = SigEnergy.step;
    for (final leg in _pulses.legs) {
      if (f.turns.containsKey(leg.cell)) continue;
      final (_, flow) = energy.tile(leg.cell, f.now);
      if (flow == null || flow.off != null) continue;
      final k = (f.now - flow.on) / step;
      if (k < 0 || k > 1) continue;
      SigEnergyMotion.pulse(canvas, p, leg, k, l.tile, f.now);
    }
  }

  void travel(
    Canvas canvas,
    SigLayout l,
    BoardScene scene,
    SigEnergy energy,
    SigFrame f,
  ) {
    _pulses.sync(scene, l);
    final fast = f.celebrateAt != null ? 1.6 : 1.0;
    for (final leg in _pulses.legs) {
      if (f.turns.containsKey(leg.cell)) continue;
      final (lit, flow) = energy.tile(leg.cell, f.now);
      if (flow == null || flow.off != null || lit < 1) continue;
      final k = SigPulses.progress(leg.depth, f.now - flow.on, speed: fast);
      if (k == null) continue;
      SigEnergyMotion.pulse(canvas, p, leg, k, l.tile, f.now);
    }
  }
}
