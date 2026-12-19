/// How a row of destination devices fits a width (Phase 18B): every icon
/// drawn is whole, nothing is dropped silently, and icons never shrink
/// below a readable size.
///
/// Order of preference:
/// 1. every device at the preferred size;
/// 2. every device, shrunk to fit (down to the readable minimum);
/// 3. identical devices grouped into one icon with a ×n count;
/// 4. as many groups as fit, then an explicit +N chip for the rest.
final class SigDeviceStripPlan {
  const SigDeviceStripPlan._({
    required this.box,
    required this.groups,
    required this.hidden,
  });

  /// Side of each icon's box, in logical pixels.
  final double box;

  /// The icons drawn, in order: index into the input and how many
  /// identical devices it stands for (1 = not grouped).
  final List<({int index, int count})> groups;

  /// Devices not drawn, shown as a +N chip (0 = no chip).
  final int hidden;

  /// Width of the +N chip.
  static const double chipWidth = 34;

  /// Plans [keys] (one per device, equal keys = identical devices) into
  /// [maxWidth], with [gap] between icons.
  static SigDeviceStripPlan fit<K>({
    required List<K> keys,
    required double maxWidth,
    required double preferred,
    required double minimum,
    double gap = 0,
  }) {
    final n = keys.length;
    if (n == 0 || maxWidth <= 0) {
      return SigDeviceStripPlan._(box: preferred, groups: const [], hidden: n);
    }
    final singles = [for (var i = 0; i < n; i++) (index: i, count: 1)];
    double sizeFor(int count) => (maxWidth - gap * (count - 1)) / count;

    final all = sizeFor(n);
    if (all >= minimum) {
      return SigDeviceStripPlan._(
        box: all.clamp(minimum, preferred),
        groups: singles,
        hidden: 0,
      );
    }

    final grouped = _group(keys);
    final g = sizeFor(grouped.length);
    if (grouped.length < n && g >= minimum) {
      return SigDeviceStripPlan._(
        box: g.clamp(minimum, preferred),
        groups: grouped,
        hidden: 0,
      );
    }

    // Some must go behind a +N chip; keep the readable minimum.
    final source = grouped.length < n ? grouped : singles;
    final room = maxWidth - chipWidth - gap;
    final fits = room <= 0 ? 0 : ((room + gap) / (minimum + gap)).floor();
    final shown = source.take(fits.clamp(0, source.length)).toList();
    final drawn = shown.fold<int>(0, (s, e) => s + e.count);
    return SigDeviceStripPlan._(
      box: minimum,
      groups: List.unmodifiable(shown),
      hidden: n - drawn,
    );
  }

  static List<({int index, int count})> _group<K>(List<K> keys) {
    final order = <K>[];
    final first = <K, int>{};
    final counts = <K, int>{};
    for (var i = 0; i < keys.length; i++) {
      final k = keys[i];
      if (!first.containsKey(k)) {
        first[k] = i;
        order.add(k);
      }
      counts[k] = (counts[k] ?? 0) + 1;
    }
    return List.unmodifiable([
      for (final k in order) (index: first[k] ?? 0, count: counts[k] ?? 1),
    ]);
  }

  /// Total width the plan occupies.
  double widthWith(double gap) {
    final icons = groups.length;
    final chip = hidden > 0 ? chipWidth + (icons > 0 ? gap : 0) : 0;
    return icons * box + (icons > 1 ? (icons - 1) * gap : 0) + chip;
  }
}
