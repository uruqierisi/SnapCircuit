import 'package:flutter/painting.dart';

/// The colour identity of one victory treatment (Phase 18.11): [bright]
/// for energy, glints and halos, [deep] behind white ribbon text, and
/// [second] for a contrasting arc colour.
final class VictoryTone {
  const VictoryTone({
    required this.bright,
    required this.deep,
    required this.second,
  });

  final Color bright;
  final Color deep;
  final Color second;
}

/// Victory treatments by level prestige: Normal is blue and electric
/// cyan, Hard is orange and gold, Super Hard is violet with crimson arcs.
/// [deep] carries white bold text at AA contrast (tested).
abstract final class VictoryTones {
  /// Title ink on every ribbon, in both themes, and its drop shadow.
  static const Color onRibbon = Color(0xFFFFFFFF);
  static const Color ribbonShadow = Color(0x99000000);

  static const VictoryTone normal = VictoryTone(
    bright: Color(0xFF38D6FF),
    deep: Color(0xFF1350B8),
    second: Color(0xFF8FEAFF),
  );

  static const VictoryTone hard = VictoryTone(
    bright: Color(0xFFFFB21F),
    deep: Color(0xFFA34500),
    second: Color(0xFFFF7A1A),
  );

  static const VictoryTone superHard = VictoryTone(
    bright: Color(0xFFD27BFF),
    deep: Color(0xFF6A1FA0),
    second: Color(0xFFFF4A6E),
  );
}
