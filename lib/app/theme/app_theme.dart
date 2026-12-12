import 'package:flutter/material.dart';

/// Provisional Light/Dark themes. Final palette and typography will come
/// from the design specification in a later phase.
abstract final class AppTheme {
  static const Color _seed = Color(0xFF00B8D4);

  static ThemeData light() => _build(Brightness.light);

  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final scheme = ColorScheme.fromSeed(
      seedColor: _seed,
      brightness: brightness,
    );
    return ThemeData(
      colorScheme: scheme,
      brightness: brightness,
      useMaterial3: true,
    );
  }
}
