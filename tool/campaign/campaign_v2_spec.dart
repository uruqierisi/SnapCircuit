import 'package:snap_circuit/game/generation/generator_params.dart';
import 'package:snap_circuit/game/levels/difficulty.dart';

/// Source of truth for campaign v2 levels 101–10,000 (Phase 16, D-070).
/// Levels 1–100 stay the original campaign v1 file, byte for byte.
///
/// Changing anything here changes generated levels: bump
/// [campaignV2Version] and regenerate the affected segments.
const int campaignV2Version = 2;

/// First generated v2 level.
const int firstV2Level = 101;

/// Difficulty tiers: broad targets, not a ramp (owner brief §4).
enum Tier {
  intermediate(101, 500),
  advanced(501, 1000),
  complex(1001, 2500),
  expert(2501, 5000),
  master(5001, 7500),
  endgame(7501, 10000);

  const Tier(this.from, this.to);
  final int from;
  final int to;

  static Tier of(int level) =>
      values.firstWhere((t) => level >= t.from && level <= t.to);
}

/// Position in the 10-level difficulty wave: relaxed levels follow hard
/// ones, so difficulty breathes instead of climbing.
enum Wave {
  relaxed(0),
  standard(0.3),
  challenging(0.55),
  hard(0.75),
  expert(0.9),
  milestone(1);

  const Wave(this.weight);

  /// 0…1 contribution to puzzle pressure.
  final double weight;

  static Wave of(int level) => switch (level % 10) {
    1 || 2 => relaxed,
    3 || 4 || 5 => standard,
    6 || 7 => challenging,
    8 => hard,
    9 => expert,
    _ => milestone,
  };
}

/// What a level must look like. Generation picks parameters inside these
/// ranges; validation checks every shipped level against them.
final class LevelProfile {
  const LevelProfile({
    required this.number,
    required this.tier,
    required this.wave,
    required this.sizes,
    required this.difficulty,
    required this.candidates,
  });

  final int number;
  final Tier tier;
  final Wave wave;

  /// Allowed square board sizes, preferred first.
  final List<int> sizes;
  final Difficulty difficulty;

  /// Acceptable puzzles generated; the highest difficulty score wins
  /// (milestones pick the best of several).
  final int candidates;

  /// 0…1 puzzle pressure from tier and wave.
  double get pressure => tier.index / 5 * 0.45 + wave.weight * 0.55;

  /// Cost window for a board of [size] (cells of the size's cost band).
  (int, int) costFor(int size) {
    final (lo, hi) = _costBand[size]!;
    final span = hi - lo;
    final (a, b) = switch (wave) {
      Wave.relaxed => (0.0, 0.45),
      Wave.standard => (0.15, 0.7),
      Wave.challenging => (0.35, 0.9),
      Wave.hard => (0.45, 0.9),
      Wave.expert || Wave.milestone => (0.5, 1.0),
    };
    return (lo + (span * a).round(), lo + (span * b).round());
  }

  (int, int) receiversFor(int size) {
    final (lo, hi) = _receivers[size]!;
    // From the complex tier on, small boards stay busy (owner brief §5).
    final busy = tier.index >= Tier.complex.index && size <= 5;
    return (busy && lo < 2 ? 2 : lo, hi);
  }

  bool allowCross(int size) =>
      size >= 5 || (size == 4 && tier.index >= Tier.complex.index);
}

/// Solution cost band per board size (from campaign v1 measurements).
const Map<int, (int, int)> _costBand = {
  3: (3, 9),
  4: (5, 14),
  5: (8, 20),
  6: (12, 28),
  7: (18, 32),
};

/// Required receivers per board size (min, max).
const Map<int, (int, int)> _receivers = {
  3: (1, 2),
  4: (1, 3),
  5: (2, 4),
  6: (2, 5),
  7: (3, 6),
};

/// Deterministic 31-bit mix of [n] and [salt] (no platform RNG).
int mix(int n, int salt) {
  var x = (n * 0x9E3779B1 + salt * 0x85EBCA77) & 0x7FFFFFFF;
  x = ((x ^ (x >> 15)) * 0x2C1B3C6D) & 0x7FFFFFFF;
  x = ((x ^ (x >> 12)) * 0x297A2D39) & 0x7FFFFFFF;
  return x ^ (x >> 15);
}

LevelProfile profileFor(int number) {
  if (number < firstV2Level || number > Tier.endgame.to) {
    throw RangeError.range(number, firstV2Level, Tier.endgame.to, 'number');
  }
  final tier = Tier.of(number);
  final wave = Wave.of(number);
  final late = tier.index >= Tier.complex.index;
  final sizes = switch (wave) {
    // The first level of each sector is a small-board breather.
    Wave.relaxed when number % 100 == 1 => const [3, 4],
    Wave.relaxed => const [4, 5],
    Wave.standard => late ? const [4, 5, 6] : const [5, 4, 6],
    Wave.challenging => late ? const [5, 6, 7] : const [5, 6],
    Wave.hard => late ? const [6, 5, 7] : const [6, 5],
    Wave.expert => const [7, 6],
    Wave.milestone => const [7, 6],
  };
  // Rotate the preferred size so neighbours differ.
  final first = mix(number, 11) % sizes.length;
  final rotated = [...sizes.skip(first), ...sizes.take(first)];
  final difficulty = switch (wave) {
    Wave.relaxed =>
      tier == Tier.intermediate ? Difficulty.easy : Difficulty.medium,
    Wave.standard => tier.index <= 1 ? Difficulty.medium : Difficulty.hard,
    Wave.challenging => tier.index <= 2 ? Difficulty.hard : Difficulty.advanced,
    Wave.hard => Difficulty.advanced,
    Wave.expert || Wave.milestone => Difficulty.expert,
  };
  return LevelProfile(
    number: number,
    tier: tier,
    wave: wave,
    sizes: rotated,
    difficulty: difficulty,
    candidates: switch (wave) {
      Wave.milestone => number % 100 == 0 ? 6 : 3,
      _ => 1,
    },
  );
}

/// Generator parameters to try for [profile], most wanted first. Later
/// entries relax the puzzle step by step (other sizes, fewer receivers,
/// the full cost band), always inside the profile. Deterministic.
List<GeneratorParams> paramsChain(LevelProfile profile) {
  final n = profile.number;
  final chain = <GeneratorParams>[];
  for (final size in profile.sizes) {
    final (rMin, rMax) = profile.receiversFor(size);
    // Big boards always carry two or more channels: more variety, and
    // single-channel 6x6/7x7 searches explode (measured, D-070).
    final minChannels = size >= 6 ? 2 : 1;
    final jitter = mix(n, 3) % 3 - 1;
    final wanted = (rMin + (profile.pressure * (rMax - rMin)).round() + jitter)
        .clamp(rMin, rMax);
    final maxChannels = profile.tier == Tier.intermediate ? 2 : 3;
    final channels =
        (1 + (profile.pressure * maxChannels).floor() + mix(n, 1) % 2 - 1)
            .clamp(minChannels, maxChannels);
    final locked = mix(n, 5) % (size - 1);
    final empty = mix(n, 2) % (size - 1);
    final (cLo, cHi) = profile.costFor(size);
    final (bLo, bHi) = _costBand[size]!;
    for (final receivers in {wanted, (wanted - 1).clamp(rMin, rMax)}) {
      final ch = channels > receivers ? receivers : channels;
      chain.add(
        GeneratorParams(
          rows: size,
          cols: size,
          receivers: receivers,
          channels: ch,
          allowCross: profile.allowCross(size),
          lockedTiles: locked,
          emptyCells: empty,
          minCost: cLo,
          maxCost: cHi,
        ),
      );
    }
    // Last resort for this size: the whole cost band.
    chain.add(
      GeneratorParams(
        rows: size,
        cols: size,
        receivers: rMin < minChannels ? minChannels : rMin,
        channels: minChannels,
        allowCross: profile.allowCross(size),
        lockedTiles: locked,
        emptyCells: empty,
        minCost: bLo,
        maxCost: bHi,
      ),
    );
  }
  return chain;
}

/// Whether [rows]x[cols] with [receivers] receivers and [cost] fits the
/// profile of level [number] (validation, owner brief §7).
/// A null [cost] skips the cost band (P9-corrected levels).
bool fitsProfile(int number, int rows, int cols, int receivers, int? cost) {
  final profile = profileFor(number);
  if (rows != cols || !profile.sizes.contains(rows)) return false;
  final (rMin, rMax) = profile.receiversFor(rows);
  final (bLo, bHi) = _costBand[rows]!;
  return receivers >= rMin &&
      receivers <= rMax &&
      (cost == null || (cost >= bLo && cost <= bHi));
}
