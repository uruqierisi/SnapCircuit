import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';

/// The way into and out of the cinematic scenes that stay dark in both
/// themes (Power Spin, Energy Crate, purchase delivery, Discovery Lab,
/// Sector and World Complete; owner decision, Phase 18D Part 2).
///
/// From Dark Mode the scene fades in as before. From Light Mode a plain
/// cross-fade turns a bright screen into a dark one in a third of a
/// second, which reads as a flash, so the light screen first dims under
/// a navy veil (the scenes' own night tone) and the scene then fades in
/// over it; closing plays the same in reverse. Reduced motion stays
/// instant (the callers pass [Duration.zero]).
abstract final class SigCinematicTransition {
  /// Share of the transition the veil takes to cover the light screen.
  static const double veilEnd = 0.55;

  /// Share of the transition after which the scene starts to appear.
  static const double sceneStart = 0.35;

  /// Whether the scene opens from the light theme of [context].
  static bool fromLightOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.light;

  /// The route's duration: longer from Light Mode, none when [still].
  static Duration duration({required bool fromLight, bool still = false}) {
    if (still) return Duration.zero;
    return fromLight ? SigMotion.cinematicIn : SigMotion.panelIn;
  }

  /// Shows the cinematic scene [builder] builds as a full-screen dialog
  /// with this transition (in at [duration], out in
  /// [SigMotion.panelIn]). The theme is read once, here: the opener's
  /// context may be gone by the time the route closes.
  ///
  /// [opaque] is for scenes that paint the whole screen: once the
  /// transition completes, the routes below stop building and ticking
  /// (Phase 18F.1 §18). Flutter keeps them visible while the route
  /// animates in or out, so the fade is unchanged.
  static Future<T?> show<T>(
    BuildContext context, {
    required Widget Function(BuildContext dialog) builder,
    Color barrierColor = const Color(0x00000000),
    bool still = false,
    bool opaque = false,
  }) {
    final light = fromLightOf(context);
    return Navigator.of(context, rootNavigator: true).push<T>(
      PageRouteBuilder<T>(
        opaque: opaque,
        barrierColor: barrierColor,
        // Entering is the slow dusk; leaving returns to the day briskly.
        transitionDuration: duration(fromLight: light, still: still),
        reverseTransitionDuration: still ? Duration.zero : SigMotion.panelIn,
        pageBuilder: (dialog, _, _) => builder(dialog),
        transitionsBuilder: (_, a, _, child) =>
            build(animation: a, fromLight: light, child: child),
      ),
    );
  }

  /// Wraps the scene [child] for the route [animation].
  static Widget build({
    required Animation<double> animation,
    required bool fromLight,
    required Widget child,
  }) {
    if (!fromLight) return FadeTransition(opacity: animation, child: child);
    final veil = CurvedAnimation(
      parent: animation,
      curve: const Interval(0, veilEnd, curve: Curves.easeOut),
    );
    final scene = CurvedAnimation(
      parent: animation,
      curve: const Interval(sceneStart, 1, curve: Curves.easeInOut),
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        FadeTransition(
          opacity: veil,
          child: const ColoredBox(
            color: SignaturePalette.cinematicVeil,
            child: SizedBox.expand(),
          ),
        ),
        FadeTransition(opacity: scene, child: child),
      ],
    );
  }
}
