/// A local calendar date as a day number: days since 1970-01-01 in the
/// player's own calendar (GDD §14: dailies follow the local date). The app
/// layer derives it from the device clock and time zone; rules only compare
/// and subtract day numbers, so they stay pure and deterministic.
abstract final class LocalDay {
  static const int _msPerDay = 86400000;

  /// The day number of the calendar date [year]-[month]-[day].
  static int of(int year, int month, int day) =>
      DateTime.utc(year, month, day).millisecondsSinceEpoch ~/ _msPerDay;

  /// `yyyy-mm-dd` for day number [day].
  static String iso(int day) {
    final d = DateTime.fromMillisecondsSinceEpoch(day * _msPerDay, isUtc: true);
    String two(int n) => n.toString().padLeft(2, '0');
    return '${d.year}-${two(d.month)}-${two(d.day)}';
  }

  /// 0 = Monday … 6 = Sunday (1970-01-01 was a Thursday).
  static int weekday(int day) => (day + 3) % 7;

  /// The day number of a `yyyy-mm-dd` date, or null if [iso] is not one.
  static int? parse(String iso) {
    final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(iso);
    if (m == null) return null;
    final y = int.parse(m.group(1)!);
    final mo = int.parse(m.group(2)!);
    final d = int.parse(m.group(3)!);
    final day = of(y, mo, d);
    return LocalDay.iso(day) == iso ? day : null;
  }
}

/// Level ids of daily challenges: `daily-yyyy-mm-dd`. They never collide
/// with campaign ids (`c001`…), so a session tells which kind it plays.
abstract final class DailyIds {
  static const String prefix = 'daily-';

  static String of(int day) => '$prefix${LocalDay.iso(day)}';

  /// The day of challenge id [id], or null for any other level.
  static int? dayOf(String id) => id.startsWith(prefix)
      ? LocalDay.parse(id.substring(prefix.length))
      : null;
}

/// Daily systems' persisted state (Phase 9, D-061): the daily reward cycle,
/// the Voltage Streak and the daily challenge.
final class DailyState {
  const DailyState({
    this.claims = 0,
    this.lastClaimDay,
    this.activeDays = const [],
    this.voltageBonusDay,
    this.challengeDay,
    this.challengeWins = 0,
  });

  static const DailyState empty = DailyState();

  /// Daily rewards claimed so far; the next step is `claims % 7`.
  final int claims;

  /// The local day of the last claim, or null before the first.
  final int? lastClaimDay;

  /// Recent active days (a claim or a challenge win), ascending, at most
  /// one window long.
  final List<int> activeDays;

  /// The day the last Full Voltage bonus was paid.
  final int? voltageBonusDay;

  /// The last day whose challenge reward was paid.
  final int? challengeDay;

  /// Daily challenges won in total.
  final int challengeWins;

  DailyState copyWith({
    int? claims,
    int? lastClaimDay,
    List<int>? activeDays,
    int? voltageBonusDay,
    int? challengeDay,
    int? challengeWins,
  }) => DailyState(
    claims: claims ?? this.claims,
    lastClaimDay: lastClaimDay ?? this.lastClaimDay,
    activeDays: activeDays ?? this.activeDays,
    voltageBonusDay: voltageBonusDay ?? this.voltageBonusDay,
    challengeDay: challengeDay ?? this.challengeDay,
    challengeWins: challengeWins ?? this.challengeWins,
  );

  /// [activeDays] with [day] added, keeping only the [window] days that
  /// end on [day].
  List<int> activeWith(int day, int window) => [
    for (final d in {...activeDays, day}.toList()..sort())
      if (d > day - window && d <= day) d,
  ];

  /// Lit bolts on [today]: active days inside the window ending today.
  /// Days in the future (a clock moved back) do not count.
  int voltage(int today, int window) =>
      activeDays.where((d) => d > today - window && d <= today).length;

  static const Set<String> keys = {
    'claims',
    'lastClaimDay',
    'activeDays',
    'voltageBonusDay',
    'challengeDay',
    'challengeWins',
  };

  Map<String, Object?> toJson() => {
    'claims': claims,
    'lastClaimDay': lastClaimDay,
    'activeDays': activeDays,
    'voltageBonusDay': voltageBonusDay,
    'challengeDay': challengeDay,
    'challengeWins': challengeWins,
  };

  /// Strict: exactly [keys]; counts are non-negative integers, days are
  /// integers or null, and active days an ascending list of integers.
  static DailyState fromJson(Map<String, Object?> json) {
    final present = json.keys.toSet();
    if (present.length != keys.length || !present.containsAll(keys)) {
      throw FormatException('daily keys must be $keys', json.keys.toString());
    }
    int count(String key) {
      final v = json[key];
      if (v is! int || v < 0) {
        throw FormatException('daily.$key must be a non-negative integer', v);
      }
      return v;
    }

    int? day(String key) {
      final v = json[key];
      if (v == null || v is int) return v as int?;
      throw FormatException('daily.$key must be an integer or null', v);
    }

    final rawActive = json['activeDays'];
    if (rawActive is! List<Object?> || rawActive.any((d) => d is! int)) {
      throw FormatException('daily.activeDays must be integers', rawActive);
    }
    final active = rawActive.cast<int>();
    for (var i = 1; i < active.length; i++) {
      if (active[i] <= active[i - 1]) {
        throw FormatException('daily.activeDays must ascend', rawActive);
      }
    }
    return DailyState(
      claims: count('claims'),
      lastClaimDay: day('lastClaimDay'),
      activeDays: List.unmodifiable(active),
      voltageBonusDay: day('voltageBonusDay'),
      challengeDay: day('challengeDay'),
      challengeWins: count('challengeWins'),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is DailyState &&
      other.claims == claims &&
      other.lastClaimDay == lastClaimDay &&
      _same(other.activeDays, activeDays) &&
      other.voltageBonusDay == voltageBonusDay &&
      other.challengeDay == challengeDay &&
      other.challengeWins == challengeWins;

  static bool _same(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
    claims,
    lastClaimDay,
    Object.hashAll(activeDays),
    voltageBonusDay,
    challengeDay,
    challengeWins,
  );
}
