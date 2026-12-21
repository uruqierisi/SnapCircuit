import 'dart:ui';

/// Colours and grades for the Phase 18 illustrated scenes (D-074): the
/// light the code adds on top of the painted art. They live in the theme
/// folder like every other colour.
abstract final class ArtTones {
  /// The mascot's visor eyes and the reactor coil: the brand cyan.
  static const Color eye = Color(0xFF5CF2FF);
  static const Color eyeCore = Color(0xFFE9FEFF);

  /// Ohmi's star eyes after a Super Hard win.
  static const Color starEye = Color(0xFFFFD84A);

  /// Warm lamp light on the island at night.
  static const Color lamp = Color(0xFFFFD27A);

  /// Reactor energy and the rim lights.
  static const Color energy = Color(0xFF39D8FF);

  /// Sparks and the celebration flare.
  static const Color spark = Color(0xFFFFF4C2);

  /// A painted island light that has no power yet (Phase 18F Living
  /// World): the deep navy of the island's rim, laid over the light.
  static const Color unlit = Color(0xFF0C1C40);

  /// Drifting cloud wisps over the Home sky, by day and by night.
  static const Color cloudDay = Color(0xFFFFFFFF);
  static const Color cloudNight = Color(0xFF8FA6D6);

  /// The faint shadow the floating island casts on the clouds.
  static const Color islandShadow = Color(0x33061430);

  /// Night grade for the daylight island and buildings in Dark mode: a
  /// cooler, darker colour matrix (row-major 4×5). Lights are added back
  /// in code, so the island reads as lit by its own lamps at night.
  static const List<double> night = [
    0.50, 0.04, 0.06, 0, 0, //
    0.02, 0.55, 0.10, 0, 4, //
    0.06, 0.10, 0.82, 0, 22, //
    0, 0, 0, 1, 0, //
  ];

  /// A locked or unpowered device: mostly desaturated and dimmed, so the
  /// powered state is unmistakable without relying on colour alone.
  static const List<double> unpowered = [
    0.30, 0.42, 0.10, 0, 6, //
    0.26, 0.48, 0.10, 0, 6, //
    0.26, 0.40, 0.20, 0, 10, //
    0, 0, 0, 1, 0, //
  ];

  /// An undiscovered device: a flat silhouette.
  static const List<double> silhouette = [
    0, 0, 0, 0, 40, //
    0, 0, 0, 0, 52, //
    0, 0, 0, 0, 78, //
    0, 0, 0, 0.92, 0, //
  ];

  /// [colour] through the 4×5 colour [matrix] (offsets in 0…255, as for
  /// `ColorFilter.matrix`): the colour a solid paint has under a
  /// `ColorFiltered` grade, so painters can draw it graded directly.
  static Color grade(Color colour, List<double> matrix) {
    final channels = [colour.r, colour.g, colour.b, colour.a];
    double row(int i) {
      var v = matrix[i * 5 + 4] / 255;
      for (var j = 0; j < 4; j++) {
        v += matrix[i * 5 + j] * channels[j];
      }
      return v.clamp(0.0, 1.0);
    }

    return Color.from(alpha: row(3), red: row(0), green: row(1), blue: row(2));
  }
}
