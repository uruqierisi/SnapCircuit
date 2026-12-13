import 'package:snap_circuit/app/theme/concepts/concept_palette.dart';
import 'package:snap_circuit/app/theme/concepts/concept_palettes.dart';

/// The three Phase 5.2 art directions (design lab only, D-052). Nothing here
/// is wired into production gameplay until the owner picks one.
enum ConceptId {
  industrial('a', 'Industrial Precision'),
  neon('b', 'Electric Neon'),
  modern('c', 'Premium Modern Casual');

  const ConceptId(this.code, this.title);

  /// Evidence folder letter (`concept_a`, …).
  final String code;
  final String title;

  /// Short label for the preview tag, e.g. `CONCEPT A`.
  String get tag => 'CONCEPT ${code.toUpperCase()}';
}

/// A concept rendered in one brightness.
final class LabLook {
  const LabLook(this.concept, {required this.dark});

  final ConceptId concept;
  final bool dark;

  ConceptPalette get palette => switch (concept) {
    ConceptId.industrial =>
      dark ? ConceptPalettes.industrialDark : ConceptPalettes.industrialLight,
    ConceptId.neon =>
      dark ? ConceptPalettes.neonDark : ConceptPalettes.neonLight,
    ConceptId.modern =>
      dark ? ConceptPalettes.modernDark : ConceptPalettes.modernLight,
  };

  @override
  bool operator ==(Object other) =>
      other is LabLook && other.concept == concept && other.dark == dark;

  @override
  int get hashCode => Object.hash(concept, dark);
}
