import 'level_audit.dart';

/// How alike neighbouring and same-sector levels are, structurally.
final class Repetition {
  const Repetition({
    required this.levels,
    required this.sameSizeNext,
    required this.sameShapeNext,
    required this.sameSignatureNext,
    required this.sectorPairs,
    required this.nearDuplicatePairs,
    required this.distinctShapesPerSector,
    required this.longestSameShapeRun,
  });

  final int levels;

  /// Consecutive pairs with the same board size.
  final int sameSizeNext;

  /// Consecutive pairs with the same size, receivers and channels.
  final int sameShapeNext;

  /// Consecutive pairs with an identical structural signature (shape and
  /// tile-type multiset).
  final int sameSignatureNext;

  /// Level pairs compared inside sectors.
  final int sectorPairs;

  /// Same-sector pairs with the same shape whose tile-type vectors differ
  /// by at most [nearDistance] tiles in total.
  final int nearDuplicatePairs;

  /// Distinct shapes per sector (one entry per sector, in order).
  final List<int> distinctShapesPerSector;

  /// Longest run of consecutive levels sharing one shape.
  final int longestSameShapeRun;

  int get pairs => levels - 1;

  /// L1 distance on tile-type vectors that still counts as near-duplicate.
  static const int nearDistance = 2;
}

/// L1 distance between two equal-length count vectors.
int l1(List<int> a, List<int> b) {
  var d = 0;
  for (var i = 0; i < a.length; i++) {
    d += (a[i] - b[i]).abs();
  }
  return d;
}

/// Whether [a] and [b] look structurally interchangeable to a player.
bool nearDuplicate(LevelAudit a, LevelAudit b) =>
    a.shape == b.shape &&
    l1(a.tiles.vector, b.tiles.vector) <= Repetition.nearDistance;

/// Measures repetition over [levels] (ascending level number).
Repetition measureRepetition(List<LevelAudit> levels) {
  var size = 0;
  var shape = 0;
  var signature = 0;
  var run = 1;
  var longest = levels.isEmpty ? 0 : 1;
  for (var i = 1; i < levels.length; i++) {
    final a = levels[i - 1];
    final b = levels[i];
    if (a.size == b.size) size++;
    if (a.signature == b.signature) signature++;
    if (a.shape == b.shape) {
      shape++;
      run++;
      if (run > longest) longest = run;
    } else {
      run = 1;
    }
  }
  final bySector = <int, List<LevelAudit>>{};
  for (final l in levels) {
    (bySector[l.sector] ??= []).add(l);
  }
  var pairs = 0;
  var near = 0;
  final distinct = <int>[];
  for (final key in bySector.keys.toList()..sort()) {
    final members = bySector[key]!;
    distinct.add({for (final l in members) l.shape}.length);
    for (var i = 0; i < members.length; i++) {
      for (var j = i + 1; j < members.length; j++) {
        pairs++;
        if (nearDuplicate(members[i], members[j])) near++;
      }
    }
  }
  return Repetition(
    levels: levels.length,
    sameSizeNext: size,
    sameShapeNext: shape,
    sameSignatureNext: signature,
    sectorPairs: pairs,
    nearDuplicatePairs: near,
    distinctShapesPerSector: distinct,
    longestSameShapeRun: longest,
  );
}
