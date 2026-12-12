import 'package:flutter/animation.dart';

/// Spacing scale (logical pixels, 4-pt grid).
abstract final class Space {
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 48;
}

/// Corner radii. V5 reference values were specified at 1080 px width; they
/// are converted at 1 dp = 3 px (typical phone density).
abstract final class Radii {
  /// Tile corner radius as a fraction of tile width (approved range 8–12 %).
  static const double tileFraction = 0.10;
  static const double tileFractionMin = 0.08;
  static const double tileFractionMax = 0.12;

  /// 17 px @ 1080 reference.
  static const double button = 6;

  /// 26–29 px @ 1080 reference.
  static const double panel = 10;

  static const double chip = 4;
  static const double board = 10;

  /// Corner radius for a tile of [tileWidth].
  static double forTile(double tileWidth) => tileWidth * tileFraction;
}

/// Layout targets.
abstract final class LayoutTokens {
  /// The puzzle board targets ~90 % of the available width.
  static const double boardWidthFraction = 0.90;

  /// Gap between tiles as a fraction of tile width.
  static const double tileGapFraction = 0.04;

  /// Minimum interactive target (Material / Apple HIG).
  static const double minTouchTarget = 48;

  /// Content width cap for large screens (Android 16+ ignores the portrait
  /// lock on ≥ 600 dp displays).
  static const double maxContentWidth = 560;
}

/// Motion durations and curves. Values are provisional and will be tuned
/// during game-feel work; every animation must reference these tokens.
abstract final class Motion {
  static const Duration press = Duration(milliseconds: 90);
  static const Duration tileRotate = Duration(milliseconds: 180);
  static const Duration snap = Duration(milliseconds: 120);
  static const Duration standard = Duration(milliseconds: 240);
  static const Duration emphasized = Duration(milliseconds: 400);
  static const Duration powerFlowPerTile = Duration(milliseconds: 60);
  static const Duration reward = Duration(milliseconds: 700);

  static const Curve rotateCurve = Curves.easeOutBack;
  static const Curve standardCurve = Curves.easeOutCubic;
  static const Curve emphasizedCurve = Curves.easeInOutCubicEmphasized;

  /// Returns [Duration.zero] when the platform requests reduced motion.
  static Duration resolve(Duration d, {required bool reduceMotion}) =>
      reduceMotion ? Duration.zero : d;
}
