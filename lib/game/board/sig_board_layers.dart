import 'dart:ui';

import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/game/board/board_scene.dart';
import 'package:snap_circuit/game/board/sig_board_painter.dart';
import 'package:snap_circuit/game/board/sig_effects.dart';
import 'package:snap_circuit/game/board/sig_energy.dart';
import 'package:snap_circuit/game/board/sig_feel.dart';
import 'package:snap_circuit/game/board/sig_layout.dart';

/// Board layers drawn around the tiles: the charging tray rim, the links
/// to devices and the sparks (split from [SigBoardPainter]).
abstract final class SigBoardLayers {
  /// The tray rim charges with the lit share of the receivers.
  static void charge(
    Canvas canvas,
    SignaturePalette p,
    SigLayout l,
    BoardScene scene,
    SigEnergy energy,
    SigFrame f,
  ) {
    final receivers = scene.puzzle.receivers;
    if (receivers.isEmpty) return;
    var lit = 0.0;
    for (final r in receivers) {
      lit += energy.device(r.id, f.now);
    }
    SigFeel.charge(
      canvas,
      l,
      p,
      lit / receivers.length,
      f.ambient ? f.now : 0,
      p.energyOf(scene.puzzle.sources.first.channel.value),
    );
  }

  static void links(
    Canvas canvas,
    SignaturePalette p,
    SigLayout l,
    BoardScene scene,
    SigEnergy energy,
    SigFrame f,
  ) {
    for (final s in scene.puzzle.sources) {
      SigEffects.link(
        canvas,
        p,
        l.tileEdge(s.anchor),
        l.deviceCenter(s.anchor),
        l.tile,
        p.energyOf(s.channel.value),
        1,
      );
    }
    for (final r in scene.puzzle.receivers) {
      SigEffects.link(
        canvas,
        p,
        l.tileEdge(r.anchor),
        l.deviceCenter(r.anchor),
        l.tile,
        p.energyOf(r.channel.value),
        energy.device(r.id, f.now),
      );
    }
  }

  static void sparks(
    Canvas canvas,
    SignaturePalette p,
    SigLayout l,
    BoardScene scene,
    SigEnergy energy,
    SigFrame f,
  ) {
    final life = energy.sparkLife();
    final anchors = {for (final r in scene.puzzle.receivers) r.id: r.anchor};
    var seed = 0;
    for (final s in energy.sparks) {
      final k = (f.now - s.at) / life;
      if (k < 0 || k > 1) continue;
      final cell = s.cell;
      final anchor = anchors[s.device];
      final at = cell != null
          ? l.tileRect(cell).center
          : anchor != null
          ? l.tileEdge(anchor)
          : null;
      if (at == null) continue;
      SigEffects.spark(
        canvas,
        at,
        l.tile * 0.62,
        p.energyOf(s.channel),
        p.coreOf(s.channel),
        k,
        seed++,
      );
    }
  }
}
