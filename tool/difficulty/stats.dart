import 'dart:math' as math;

/// Summary of a numeric sample: mean, median, p90, min, max.
final class Dist {
  const Dist({
    required this.n,
    required this.mean,
    required this.median,
    required this.p90,
    required this.min,
    required this.max,
  });

  /// Summarises [values]. An empty sample gives all zeros.
  factory Dist.of(Iterable<num> values) {
    final sorted = values.map((v) => v.toDouble()).toList()..sort();
    if (sorted.isEmpty) {
      return const Dist(n: 0, mean: 0, median: 0, p90: 0, min: 0, max: 0);
    }
    final sum = sorted.fold(0.0, (a, b) => a + b);
    return Dist(
      n: sorted.length,
      mean: sum / sorted.length,
      median: quantile(sorted, 0.5),
      p90: quantile(sorted, 0.9),
      min: sorted.first,
      max: sorted.last,
    );
  }

  final int n;
  final double mean;
  final double median;
  final double p90;
  final double min;
  final double max;

  /// "mean / median / p90" with [digits] decimals.
  String cell([int digits = 1]) =>
      '${mean.toStringAsFixed(digits)} / ${_fmt(median, digits)} / '
      '${_fmt(p90, digits)}';

  static String _fmt(double v, int digits) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(digits);
}

/// Linear-interpolated quantile [q] (0…1) of an ascending [sorted] list.
double quantile(List<double> sorted, double q) {
  if (sorted.isEmpty) return 0;
  final pos = (sorted.length - 1) * q;
  final lo = pos.floor();
  final hi = pos.ceil();
  return sorted[lo] + (sorted[hi] - sorted[lo]) * (pos - lo);
}

/// Median of [values] (any order).
double median(Iterable<num> values) =>
    quantile(values.map((v) => v.toDouble()).toList()..sort(), 0.5);

/// Mean of [values]; 0 for an empty sample.
double mean(Iterable<num> values) {
  var n = 0;
  var sum = 0.0;
  for (final v in values) {
    n++;
    sum += v;
  }
  return n == 0 ? 0 : sum / n;
}

/// Least-squares slope of [ys] over [xs] (0 when xs has no spread).
double slope(List<double> xs, List<double> ys) {
  final mx = mean(xs);
  final my = mean(ys);
  var num = 0.0;
  var den = 0.0;
  for (var i = 0; i < xs.length; i++) {
    num += (xs[i] - mx) * (ys[i] - my);
    den += (xs[i] - mx) * (xs[i] - mx);
  }
  return den == 0 ? 0 : num / den;
}

/// Pearson correlation of [xs] and [ys] (0 when either is constant).
double correlation(List<double> xs, List<double> ys) {
  final mx = mean(xs);
  final my = mean(ys);
  var sxy = 0.0;
  var sxx = 0.0;
  var syy = 0.0;
  for (var i = 0; i < xs.length; i++) {
    sxy += (xs[i] - mx) * (ys[i] - my);
    sxx += (xs[i] - mx) * (xs[i] - mx);
    syy += (ys[i] - my) * (ys[i] - my);
  }
  if (sxx == 0 || syy == 0) return 0;
  return sxy / math.sqrt(sxx * syy);
}
