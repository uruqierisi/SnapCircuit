import 'package:flutter/painting.dart';

/// Achievement medal metals (Phase 17.7): (face, shade) per tier, with
/// [none] as an unearned, engraved slot.
abstract final class MedalColors {
  static const (Color, Color) bronze = (Color(0xFFE39A5B), Color(0xFF8E4A1C));
  static const (Color, Color) silver = (Color(0xFFE8EDF5), Color(0xFF8792A6));
  static const (Color, Color) gold = (Color(0xFFFFD34D), Color(0xFFB87800));
}
