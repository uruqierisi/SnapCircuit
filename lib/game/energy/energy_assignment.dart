import 'package:snap_circuit/game/energy/energy_kind.dart';

/// Which energy identity each logical channel of a level shows (Phase 18E).
///
/// Deterministic: a pure function of the campaign level number (or a
/// daily challenge's id), so a level looks the same after a retry, a
/// relaunch, a theme change or a restored save. It never reads or changes
/// the puzzle. It maps channel `0, 1, 2…` one-to-one onto identities:
/// one network always shows one identity, two channels never share one.
abstract final class EnergyAssignment {
  /// Levels per world (10,000 levels in 20 worlds).
  static const int levelsPerWorld = 500;

  /// Each world's energy personality, after its name and art direction
  /// (`CampaignStructure.worldNames`), three that never form a
  /// [EnergyKind.confusable] pair. Identities not yet unlocked are
  /// skipped. World 1 cycles through every identity it has introduced.
  static const List<List<EnergyKind>> worldPalettes = [
    // 1 Starter Power Grid: everything as it unlocks (see [_prefs]).
    [EnergyKind.electricBlue, EnergyKind.solarOrange],
    // 2 Relay District
    [EnergyKind.electricBlue, EnergyKind.solarOrange, EnergyKind.plasmaGreen],
    // 3 Robotics Laboratory
    [EnergyKind.cryoCyan, EnergyKind.solarOrange, EnergyKind.fusionPink],
    // 4 Battery Factory
    [EnergyKind.plasmaGreen, EnergyKind.goldenEnergy, EnergyKind.electricBlue],
    // 5 Neon Network
    [EnergyKind.fusionPink, EnergyKind.cryoCyan, EnergyKind.goldenEnergy],
    // 6 High Voltage Station
    [EnergyKind.quantumPurple, EnergyKind.goldenEnergy, EnergyKind.plasmaGreen],
    // 7 Industrial Automation
    [EnergyKind.solarOrange, EnergyKind.electricBlue, EnergyKind.fusionPink],
    // 8 Solar Research Facility
    [EnergyKind.goldenEnergy, EnergyKind.reactorRed, EnergyKind.cryoCyan],
    // 9 Fusion Laboratory
    [EnergyKind.fusionPink, EnergyKind.goldenEnergy, EnergyKind.plasmaGreen],
    // 10 Underground Power Vault
    [EnergyKind.reactorRed, EnergyKind.goldenEnergy, EnergyKind.electricBlue],
    // 11 Quantum Circuit Center
    [EnergyKind.quantumPurple, EnergyKind.solarOrange, EnergyKind.plasmaGreen],
    // 12 Autonomous City
    [EnergyKind.electricBlue, EnergyKind.plasmaGreen, EnergyKind.fusionPink],
    // 13 Magnetic Core
    [EnergyKind.reactorRed, EnergyKind.electricBlue, EnergyKind.fusionPink],
    // 14 Orbital Power Station
    [EnergyKind.electricBlue, EnergyKind.goldenEnergy, EnergyKind.fusionPink],
    // 15 Deep Energy Reactor
    [EnergyKind.reactorRed, EnergyKind.goldenEnergy, EnergyKind.quantumPurple],
    // 16 Cryogenic Laboratory
    [EnergyKind.cryoCyan, EnergyKind.fusionPink, EnergyKind.reactorRed],
    // 17 Electric Megacity
    [EnergyKind.fusionPink, EnergyKind.electricBlue, EnergyKind.goldenEnergy],
    // 18 Advanced Fusion Grid
    [EnergyKind.fusionPink, EnergyKind.plasmaGreen, EnergyKind.solarOrange],
    // 19 Infinite Power Network
    [EnergyKind.plasmaGreen, EnergyKind.quantumPurple, EnergyKind.goldenEnergy],
    // 20 Ultimate Circuit Core
    [EnergyKind.goldenEnergy, EnergyKind.cryoCyan, EnergyKind.fusionPink],
  ];

  /// 0-based world of campaign level [number].
  static int worldOf(int number) =>
      ((number - 1) ~/ levelsPerWorld).clamp(0, worldPalettes.length - 1);

  /// The identities of campaign level [number] with [channels] channels
  /// (channel `i` shows element `i`).
  static List<EnergyKind> forLevel(int number, int channels) {
    final n = number < 1 ? 1 : number;
    final unlocked = EnergyKind.unlockedAt(n);
    return _fill(_lead(n), channels, [..._prefs(n), ...unlocked]);
  }

  /// A daily challenge [id] with [channels] channels, using the
  /// identities unlocked at the player's [unlockedLevel].
  static List<EnergyKind> forChallenge(
    String id,
    int channels,
    int unlockedLevel,
  ) {
    final unlocked = EnergyKind.unlockedAt(
      unlockedLevel < 1 ? 1 : unlockedLevel,
    );
    final primary = unlocked[_hash(id) % unlocked.length];
    return _fill(primary, channels, unlocked);
  }

  /// Levels during which a newly unlocked identity leads every other one.
  static const int freshLevels = 30;

  /// Identities level [n] prefers, most wanted first: world 1 cycles
  /// through everything unlocked, later worlds through their palette.
  static List<EnergyKind> _prefs(int n) {
    final unlocked = EnergyKind.unlockedAt(n);
    final world = worldOf(n);
    if (world == 0) return unlocked;
    return [
      for (final k in worldPalettes[world])
        if (unlocked.contains(k)) k,
    ];
  }

  /// The identity introduced most recently, while it is new (it then
  /// leads every other level so the player meets it).
  static EnergyKind? _fresh(int n) {
    final unlocked = EnergyKind.unlockedAt(n);
    final newest = unlocked.last;
    final isNew =
        newest.unlockLevel > 1 && n - newest.unlockLevel < freshLevels;
    return isNew ? newest : null;
  }

  /// Lead identity of every level so far (index `n - 1`), built in order
  /// so each one can avoid its predecessor. A pure function of `n`.
  static final List<EnergyKind> _leads = [];

  /// The identity of channel 0 on level [n]: never the one of level
  /// `n - 1`; a fresh identity leads every other level; otherwise a
  /// seeded pick from the level's preferences.
  static EnergyKind _lead(int n) {
    while (_leads.length < n) {
      final m = _leads.length + 1;
      final prev = m == 1 ? null : _leads[m - 2];
      final fresh = _fresh(m);
      final pool = [
        for (final k in fresh == null ? _prefs(m) : [fresh, ..._prefs(m)])
          if (k != prev) k,
      ];
      final unique = pool.toSet().toList();
      _leads.add(
        m == 1
            ? EnergyKind.electricBlue
            : fresh != null && prev != fresh
            ? fresh
            : unique[_mix(m) % unique.length],
      );
    }
    return _leads[n - 1];
  }

  /// [primary] first, then distinct identities from [order]: the
  /// earliest clash-free set (no [EnergyKind.confusable] pair) when one
  /// exists, else the earliest distinct ones; identities not yet
  /// unlocked only when a level has more channels than are open.
  static List<EnergyKind> _fill(
    EnergyKind primary,
    int channels,
    List<EnergyKind> order,
  ) {
    final open = [
      for (final k in {...order})
        if (k != primary) k,
    ];
    final clean = _search([primary], open, 0, channels);
    if (clean != null) return clean;
    final out = <EnergyKind>[primary];
    for (final k in [...open, ...EnergyKind.values]) {
      if (out.length >= channels) break;
      if (!out.contains(k)) out.add(k);
    }
    return out;
  }

  /// Depth-first search for a clash-free extension of [chosen] to
  /// [channels] identities, trying [open] in order from [from].
  static List<EnergyKind>? _search(
    List<EnergyKind> chosen,
    List<EnergyKind> open,
    int from,
    int channels,
  ) {
    if (chosen.length >= channels) return chosen;
    for (var i = from; i < open.length; i++) {
      final k = open[i];
      if (chosen.any((c) => EnergyKind.confusing(c, k))) continue;
      final found = _search([...chosen, k], open, i + 1, channels);
      if (found != null) return found;
    }
    return null;
  }

  static int _mix(int x) {
    var h = (x * 0x9E3779B1) & 0x7fffffff;
    h ^= h >> 15;
    return h;
  }

  static int _hash(String s) {
    var h = 0;
    for (final c in s.codeUnits) {
      h = (h * 31 + c) & 0x7fffffff;
    }
    return h;
  }
}
