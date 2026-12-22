import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:snap_circuit/game/board/board_scene.dart';
import 'package:snap_circuit/game/board/sig_board_game.dart';
import 'package:snap_circuit/shared/signature/sig_failure.dart';
import 'package:snap_circuit/shared/signature/sig_victory.dart';

/// The result-state transition of Concept D (Phase 5.4): when a victory
/// or failure panel rises, the board assembly (frame and devices) glides
/// up, scaling down only if it must, so the panel never covers a tile or
/// a device. All coordinates are in the board area's own space.
abstract final class SigResultLift {
  /// Clear space kept between the assembly and the panel top.
  static const double gap = 10;

  /// Where [assembly] rests while a panel whose top is [room] (from the
  /// board area's top) is shown. Unchanged when it already fits.
  static Rect target(Rect assembly, double room) {
    final avail = room - gap;
    if (assembly.isEmpty || avail <= 0 || assembly.bottom <= avail) {
      return assembly;
    }
    final s = math.min(1, avail / assembly.height);
    final w = assembly.width * s;
    final h = assembly.height * s;
    // As low as possible (close to where it was), never above the area.
    final top = math.max(0, math.min(assembly.top, avail - h)).toDouble();
    return Rect.fromLTWH(assembly.center.dx - w / 2, top, w, h);
  }

  /// The board transform for [scene] while a result panel rises: [area]
  /// is the board area, [below] the screen height under its top and
  /// [inset] the bottom safe-area inset; [k] is the lift progress.
  /// [moment] is extra room kept free above a victory panel for its
  /// headline (Phase 18F.1 §9.2).
  static Matrix4 forBoard(
    BoardScene scene,
    Size area,
    double below,
    double inset, {
    required bool failure,
    required double k,
    double moment = 0,
  }) {
    if (k <= 0) return Matrix4.identity();
    final assembly = SigBoardGame.layoutFor(
      scene,
      area.width,
      area.height,
    ).assembly;
    final panel = failure
        ? SigFailure.liftHeight
        : SigVictory.panelHeight + SigVictory.starOverhang + moment;
    return transform(assembly, target(assembly, below - panel - inset), k);
  }

  /// The transform moving [from] towards [to] at progress [k] (0…1),
  /// eased so the board settles as the panel lands.
  static Matrix4 transform(Rect from, Rect to, double k) {
    if (from.isEmpty || from == to) return Matrix4.identity();
    final e = Curves.easeOutCubic.transform(k.clamp(0.0, 1.0));
    final r = Rect.lerp(from, to, e) ?? from;
    final s = r.width / from.width;
    return Matrix4.identity()
      ..translateByDouble(r.left, r.top, 0, 1)
      ..scaleByDouble(s, s, 1, 1)
      ..translateByDouble(-from.left, -from.top, 0, 1);
  }
}
