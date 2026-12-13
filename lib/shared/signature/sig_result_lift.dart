import 'dart:math' as math;

import 'package:flutter/widgets.dart';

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
