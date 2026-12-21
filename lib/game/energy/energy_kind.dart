/// The eight energy identities of Phase 18E (owner brief).
///
/// An identity is presentation only. The circuit engine works with
/// [ChannelId]s; each level maps its channels one-to-one onto identities
/// (`EnergyAssignment`), so a continuous network always shows one
/// identity and two different channels never share one. Colours live in
/// the theme (`EnergyTones`); this file stays pure Dart.
enum EnergyKind {
  electricBlue('ELECTRIC BLUE', 1, EnergyMotion.arcs, 0),
  solarOrange('SOLAR ORANGE', 1, EnergyMotion.sparks, 1),
  plasmaGreen('PLASMA GREEN', 21, EnergyMotion.flow, 2),
  quantumPurple('QUANTUM PURPLE', 51, EnergyMotion.doublePulse, 4),
  reactorRed('REACTOR RED', 101, EnergyMotion.waves, 5),
  cryoCyan('CRYO CYAN', 201, EnergyMotion.shimmer, 6),
  goldenEnergy('GOLDEN ENERGY', 351, EnergyMotion.motes, 7),
  fusionPink('FUSION PINK', 501, EnergyMotion.sweep, 3);

  const EnergyKind(this.label, this.unlockLevel, this.motion, this.symbol);

  /// Display name.
  final String label;

  /// First campaign level that may show this identity.
  final int unlockLevel;

  /// How its current moves (`SigPulses` styles).
  final EnergyMotion motion;

  /// Index of its colour-independent shape in `ChannelSymbol.values`.
  /// The first six keep the shapes the channels had before Phase 18E
  /// (blue circle, orange diamond, green square, pink triangle, purple
  /// hexagon, red pentagon).
  final int symbol;

  /// Identities available on campaign level [number], in introduction
  /// order.
  static List<EnergyKind> unlockedAt(int number) => [
    for (final k in values)
      if (k.unlockLevel <= number) k,
  ];

  /// The identity first shown on campaign level [number] (Plasma Green on
  /// 21…), or null. Level 1 opens two at once and is no discovery.
  static EnergyKind? discoveredAt(int number) {
    if (number <= 1) return null;
    for (final k in values) {
      if (k.unlockLevel == number) return k;
    }
    return null;
  }

  /// The identity the level after [number] discovers, for a preview.
  static EnergyKind? discoveredAfter(int number) => discoveredAt(number + 1);

  /// Pairs that read alike for many players: similar hue, or merged by a
  /// common colour-vision deficiency (simulated in
  /// `energy_tones_test.dart`). A level avoids showing both whenever it
  /// can; their shapes always differ.
  static const Set<(EnergyKind, EnergyKind)> confusable = {
    (electricBlue, cryoCyan),
    (electricBlue, quantumPurple),
    (solarOrange, goldenEnergy),
    (solarOrange, reactorRed),
    (plasmaGreen, reactorRed),
    (plasmaGreen, cryoCyan),
    (quantumPurple, fusionPink),
    (quantumPurple, cryoCyan),
  };

  /// Whether [a] and [b] form a [confusable] pair.
  static bool confusing(EnergyKind a, EnergyKind b) =>
      confusable.contains((a, b)) || confusable.contains((b, a));
}

/// The movement character of an identity's current.
enum EnergyMotion {
  /// Sharp short pulses with small arcs (Electric Blue).
  arcs,

  /// A flowing comet shedding small sparks (Solar Orange).
  sparks,

  /// A long, continuous luminous flow (Plasma Green).
  flow,

  /// Two pulses close together (Quantum Purple).
  doublePulse,

  /// A strong pulse that swells rhythmically (Reactor Red).
  waves,

  /// A thin bright travelling highlight (Cryo Cyan).
  shimmer,

  /// A pulse trailing small light particles (Golden Energy).
  motes,

  /// A pulse that sways side to side (Fusion Pink).
  sweep,
}
