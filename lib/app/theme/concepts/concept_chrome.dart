import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:snap_circuit/app/theme/app_typography.dart';

/// Shape and type tokens of one Phase 5.2 concept's UI chrome (design lab
/// only, D-052). Colours come from `ConceptPalette`; widgets apply them.
@immutable
class ConceptChrome {
  const ConceptChrome({
    required this.panelRadius,
    required this.buttonRadius,
    required this.cardRadius,
    required this.borderWidth,
    required this.labelSpacing,
    required this.numeral,
    required this.levelNumeral,
    required this.label,
    required this.title,
    required this.body,
    required this.button,
    required this.glowNumerals,
  });

  final double panelRadius;
  final double buttonRadius;
  final double cardRadius;
  final double borderWidth;
  final double labelSpacing;

  /// Moves readout digits.
  final TextStyle numeral;

  /// Level number in the HUD.
  final TextStyle levelNumeral;

  /// Small uppercase captions.
  final TextStyle label;

  /// Card headlines ("LEVEL COMPLETE").
  final TextStyle title;
  final TextStyle body;
  final TextStyle button;

  /// Neon numerals carry a light bloom.
  final bool glowNumerals;

  /// Concept A: tight machined radii, condensed stencil-like headlines.
  static const ConceptChrome industrial = ConceptChrome(
    panelRadius: 6,
    buttonRadius: 4,
    cardRadius: 8,
    borderWidth: 1,
    labelSpacing: 1.6,
    numeral: TextStyle(
      fontFamily: FontFamilies.display,
      fontWeight: FontWeight.w700,
      fontSize: 34,
      height: 1,
      letterSpacing: 2,
      fontFeatures: [FontFeature.tabularFigures()],
    ),
    levelNumeral: TextStyle(
      fontFamily: FontFamilies.display,
      fontWeight: FontWeight.w700,
      fontSize: 30,
      height: 1,
      letterSpacing: 1,
    ),
    label: TextStyle(
      fontFamily: FontFamilies.body,
      fontWeight: FontWeight.w700,
      fontSize: 10,
      letterSpacing: 1.6,
    ),
    title: TextStyle(
      fontFamily: FontFamilies.display,
      fontWeight: FontWeight.w700,
      fontSize: 34,
      height: 1,
      letterSpacing: 2.4,
    ),
    body: TextStyle(fontFamily: FontFamilies.body, fontSize: 13, height: 1.3),
    button: TextStyle(
      fontFamily: FontFamilies.display,
      fontWeight: FontWeight.w700,
      fontSize: 18,
      letterSpacing: 1.6,
    ),
    glowNumerals: false,
  );

  /// Concept B: softer glass radii, wide-tracked labels, glowing digits.
  static const ConceptChrome neon = ConceptChrome(
    panelRadius: 14,
    buttonRadius: 12,
    cardRadius: 20,
    borderWidth: 1.2,
    labelSpacing: 2.4,
    numeral: TextStyle(
      fontFamily: FontFamilies.display,
      fontWeight: FontWeight.w700,
      fontSize: 36,
      height: 1,
      fontFeatures: [FontFeature.tabularFigures()],
    ),
    levelNumeral: TextStyle(
      fontFamily: FontFamilies.display,
      fontWeight: FontWeight.w700,
      fontSize: 30,
      height: 1,
    ),
    label: TextStyle(
      fontFamily: FontFamilies.body,
      fontWeight: FontWeight.w700,
      fontSize: 10,
      letterSpacing: 2.4,
    ),
    title: TextStyle(
      fontFamily: FontFamilies.display,
      fontWeight: FontWeight.w700,
      fontSize: 34,
      height: 1,
      letterSpacing: 3,
    ),
    body: TextStyle(fontFamily: FontFamilies.body, fontSize: 13, height: 1.3),
    button: TextStyle(
      fontFamily: FontFamilies.body,
      fontWeight: FontWeight.w700,
      fontSize: 15,
      letterSpacing: 1.6,
    ),
    glowNumerals: true,
  );

  /// Concept C: large friendly radii, heavy numerals, sentence-case body.
  static const ConceptChrome modern = ConceptChrome(
    panelRadius: 18,
    buttonRadius: 16,
    cardRadius: 26,
    borderWidth: 0,
    labelSpacing: 0.8,
    numeral: TextStyle(
      fontFamily: FontFamilies.display,
      fontWeight: FontWeight.w700,
      fontSize: 36,
      height: 1,
      fontFeatures: [FontFeature.tabularFigures()],
    ),
    levelNumeral: TextStyle(
      fontFamily: FontFamilies.display,
      fontWeight: FontWeight.w700,
      fontSize: 32,
      height: 1,
    ),
    label: TextStyle(
      fontFamily: FontFamilies.body,
      fontWeight: FontWeight.w700,
      fontSize: 11,
      letterSpacing: 0.8,
    ),
    title: TextStyle(
      fontFamily: FontFamilies.display,
      fontWeight: FontWeight.w700,
      fontSize: 36,
      height: 1,
      letterSpacing: 0.6,
    ),
    body: TextStyle(fontFamily: FontFamilies.body, fontSize: 14, height: 1.3),
    button: TextStyle(
      fontFamily: FontFamilies.body,
      fontWeight: FontWeight.w700,
      fontSize: 16,
    ),
    glowNumerals: false,
  );
}
