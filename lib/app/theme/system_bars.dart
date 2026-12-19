import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// System status and navigation bar styling (Phase 18B).
///
/// The bars are transparent (edge to edge) and their icons contrast with
/// the surface under them: dark icons on light surfaces, light icons on
/// dark ones. The app root declares the theme's style; full-screen dark
/// overlays (scrims, celebrations, the intro) declare [SigSystemBars.onDark]
/// themselves. Flutter applies the top-most region under each bar, so the
/// style follows routes, dialogs and theme changes without manual restore.
abstract final class SigSystemBars {
  /// Bars over a surface; [dark] = the surface under the bars is dark.
  static SystemUiOverlayStyle over({required bool dark}) =>
      SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        // Android reads the icon brightness, iOS the bar (content) brightness.
        statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
        statusBarBrightness: dark ? Brightness.dark : Brightness.light,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarDividerColor: Colors.transparent,
        systemNavigationBarIconBrightness: dark
            ? Brightness.light
            : Brightness.dark,
        systemStatusBarContrastEnforced: false,
        systemNavigationBarContrastEnforced: false,
      );

  static final SystemUiOverlayStyle onDark = over(dark: true);
  static final SystemUiOverlayStyle onLight = over(dark: false);
}

/// Declares the bar style for everything [child] paints under the bars.
class SigSystemBarsRegion extends StatelessWidget {
  const SigSystemBarsRegion({
    required this.dark,
    required this.child,
    super.key,
  });

  /// The theme's style: dark icons in Light mode, light icons in Dark.
  factory SigSystemBarsRegion.theme(BuildContext context, Widget child) =>
      SigSystemBarsRegion(
        dark: Theme.of(context).brightness == Brightness.dark,
        child: child,
      );

  /// True when the surface under the bars is dark.
  final bool dark;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SigSystemBars.over(dark: dark),
    child: child,
  );
}
