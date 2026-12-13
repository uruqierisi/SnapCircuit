import 'package:snap_circuit/design_lab/art/concept_art.dart';
import 'package:snap_circuit/design_lab/art/industrial_art.dart';
import 'package:snap_circuit/design_lab/art/modern_art.dart';
import 'package:snap_circuit/design_lab/art/neon_art.dart';
import 'package:snap_circuit/design_lab/concept.dart';

final Map<LabLook, ConceptArt> _cache = {};

/// The (cached) art of [look].
ConceptArt artFor(LabLook look) => _cache[look] ??= switch (look.concept) {
  ConceptId.industrial => IndustrialArt(look.palette, dark: look.dark),
  ConceptId.neon => NeonArt(look.palette, dark: look.dark),
  ConceptId.modern => ModernArt(look.palette, dark: look.dark),
};

/// Tile corner radius for [concept] at [tile] width (8–12 % band).
double tileRadiusFor(ConceptId concept, double tile) => switch (concept) {
  ConceptId.industrial => tile * 0.08,
  ConceptId.neon => tile * 0.10,
  ConceptId.modern => ModernArt.radiusFor(tile),
};
