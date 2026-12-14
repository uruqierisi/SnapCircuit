/// Daily Power Spin state (Phase 17, D-072): the local day of the last
/// spin and the section it landed on. The outcome is sampled and saved in
/// one state change, before any animation runs.
final class SpinState {
  const SpinState({this.lastDay, this.lastSection, this.spins = 0});

  static const SpinState empty = SpinState();

  /// Local day number of the last spin; null when never spun.
  final int? lastDay;

  /// Section index (0-based) the last spin landed on.
  final int? lastSection;

  /// Lifetime spins.
  final int spins;

  /// Whether a spin is free on [today]. A clock moved back before the last
  /// spin never grants another one.
  bool canSpin(int today) {
    final last = lastDay;
    return last == null || today > last;
  }

  static const Set<String> keys = {'lastDay', 'lastSection', 'spins'};

  Map<String, Object?> toJson() => {
    'lastDay': lastDay,
    'lastSection': lastSection,
    'spins': spins,
  };

  static SpinState fromJson(Map<String, Object?> json) {
    if (json.keys.toSet().difference(keys).isNotEmpty ||
        !keys.every(json.containsKey)) {
      throw FormatException('spin keys must be $keys', json.keys.toString());
    }
    final day = json['lastDay'];
    final section = json['lastSection'];
    final spins = json['spins'];
    if (day != null && day is! int) {
      throw FormatException('spin.lastDay must be an integer or null', day);
    }
    if (section != null && (section is! int || section < 0)) {
      throw FormatException('spin.lastSection must be an index', section);
    }
    if (spins is! int || spins < 0) {
      throw FormatException('spin.spins must be a non-negative integer', spins);
    }
    if ((day == null) != (section == null)) {
      throw const FormatException('spin.lastDay and lastSection go together');
    }
    return SpinState(
      lastDay: day as int?,
      lastSection: section as int?,
      spins: spins,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is SpinState &&
      other.lastDay == lastDay &&
      other.lastSection == lastSection &&
      other.spins == spins;

  @override
  int get hashCode => Object.hash(lastDay, lastSection, spins);
}
