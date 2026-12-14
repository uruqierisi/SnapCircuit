import 'stats.dart';

/// One value that stands out from its reference group.
final class Spike {
  const Spike(this.index, this.value, this.reference);

  /// Position in the input series.
  final int index;
  final double value;

  /// Median of the comparison group.
  final double reference;

  double get ratio => reference == 0 ? double.infinity : value / reference;
}

/// Values above [factor] × the median of their neighbourhood: up to
/// [radius] values on each side, the value itself excluded. With radius 5
/// that is the surrounding 10 levels.
List<Spike> neighbourhoodSpikes(
  List<double> values, {
  int radius = 5,
  double factor = 2,
}) {
  final spikes = <Spike>[];
  for (var i = 0; i < values.length; i++) {
    final around = [
      for (var j = i - radius; j <= i + radius; j++)
        if (j != i && j >= 0 && j < values.length) values[j],
    ];
    if (around.isEmpty) continue;
    final ref = median(around);
    if (values[i] > factor * ref) spikes.add(Spike(i, values[i], ref));
  }
  return spikes;
}

/// Values above [factor] × the median of the other members of their group
/// ([groupOf] gives each index a key). Used for wave-adjusted spikes: the
/// same wave slot within one sector.
List<Spike> groupSpikes(
  List<double> values,
  Object Function(int index) groupOf, {
  double factor = 1.5,
}) {
  final groups = <Object, List<int>>{};
  for (var i = 0; i < values.length; i++) {
    (groups[groupOf(i)] ??= []).add(i);
  }
  final spikes = <Spike>[];
  for (final members in groups.values) {
    for (final i in members) {
      final others = [
        for (final j in members)
          if (j != i) values[j],
      ];
      if (others.isEmpty) continue;
      final ref = median(others);
      if (values[i] > factor * ref) spikes.add(Spike(i, values[i], ref));
    }
  }
  spikes.sort((a, b) => a.index.compareTo(b.index));
  return spikes;
}

/// A run of consecutive series positions [from]..[to] (inclusive).
final class Plateau {
  const Plateau(this.from, this.to, this.mean);

  final int from;
  final int to;
  final double mean;

  int get length => to - from + 1;
}

/// Maximal runs of at least [minLength] values that each stay within
/// ±[tolerance] (relative) of the run's first value. On sector means this
/// finds stretches where difficulty stops moving.
List<Plateau> plateaus(
  List<double> series, {
  double tolerance = 0.05,
  int minLength = 5,
}) {
  final found = <Plateau>[];
  var start = 0;
  while (start < series.length) {
    final base = series[start];
    var end = start;
    while (end + 1 < series.length &&
        (series[end + 1] - base).abs() <= tolerance * base.abs()) {
      end++;
    }
    if (end - start + 1 >= minLength) {
      found.add(Plateau(start, end, mean(series.sublist(start, end + 1))));
      start = end + 1;
    } else {
      start++;
    }
  }
  return found;
}
