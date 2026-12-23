import 'package:snap_circuit/game/boosters/booster_type.dart';
import 'package:snap_circuit/game/economy/overcharge_config.dart';

/// How an attempt ended, as the OVERCHARGE win streak sees it.
enum StreakEvent {
  /// A campaign level completed for the first time in the current
  /// progress (also after a private campaign reset): the streak grows.
  firstClear,

  /// A level the player had already completed, or a daily challenge:
  /// neither grows nor breaks the streak (no replay farming, no penalty
  /// for practising).
  neutral,

  /// A finalised loss (Out of Moves, settled): the streak resets.
  loss,

  /// A restart or exit that spent moves: treated as a loss, but costs no
  /// life (a fresh attempt cannot hide a lost one).
  abandonAfterMoves,

  /// A restart before any move: nothing happened, nothing changes.
  abandonUntouched,
}

/// The OVERCHARGE win streak (Phase 18F, brief §11): consecutive
/// qualifying wins in cycles of five stages, and the boosters it granted
/// today (capped). Persisted in the save (v12), so closing the app,
/// backgrounding or a new day never breaks it.
final class OverchargeState {
  const OverchargeState({
    this.streak = 0,
    this.best = 0,
    this.grantDay,
    this.grantsToday = 0,
  });

  static const OverchargeState empty = OverchargeState();

  /// Consecutive qualifying wins (keeps counting beyond five).
  final int streak;

  /// Longest streak reached.
  final int best;

  /// Local day of the last booster grant, and grants on that day.
  final int? grantDay;
  final int grantsToday;

  static const int stages = 5;

  /// Stage 1…5 of the current cycle (0 without a streak). The sixth win
  /// starts a new cycle at stage 1; the streak number keeps growing.
  int get stage => streak == 0 ? 0 : (streak - 1) % stages + 1;

  /// Applies [event]. Pure: the result says what to grant, if anything.
  ///
  /// [grantable] is false for a first clear of a level whose stars were
  /// paid before a private campaign reset (D-098 paid history): the
  /// streak still grows, but such a win never pays a streak booster and
  /// no reward is promised for it (Phase 18F.1 §11.1).
  ///
  /// Past five wins the cycle restarts at stage 1 and the streak number
  /// keeps growing, so wins 10, 15, … reach stage 5 again; each can grant
  /// only if no streak booster was granted on [day] yet. Midnight does
  /// not break a streak; the cap is per local calendar day of the win.
  StreakStep after(
    StreakEvent event, {
    required OverchargeConfig config,
    int? day,
    bool grantable = true,
  }) {
    switch (event) {
      case StreakEvent.neutral || StreakEvent.abandonUntouched:
        return StreakStep(this, advanced: false);
      case StreakEvent.loss || StreakEvent.abandonAfterMoves:
        return StreakStep(
          OverchargeState(
            best: best,
            grantDay: grantDay,
            grantsToday: grantsToday,
          ),
          advanced: false,
          broke: streak > 0,
        );
      case StreakEvent.firstClear:
        final next = streak + 1;
        final grown = OverchargeState(
          streak: next,
          best: next > best ? next : best,
          grantDay: grantDay,
          grantsToday: grantsToday,
        );
        final grant = config.grantAt(grown.stage);
        if (grant == null ||
            !config.grantsEnabled ||
            day == null ||
            !grantable) {
          return StreakStep(grown, advanced: true);
        }
        // A day before the last grant (clock set back) counts as used up.
        final last = grantDay;
        final used = last == null || day > last
            ? 0
            : day == last
            ? grantsToday
            : config.dailyGrantCap;
        if (used >= config.dailyGrantCap) {
          return StreakStep(grown, advanced: true, capped: grant);
        }
        return StreakStep(
          OverchargeState(
            streak: grown.streak,
            best: grown.best,
            grantDay: day,
            grantsToday: used + 1,
          ),
          advanced: true,
          grant: grant,
        );
    }
  }

  static const Set<String> keys = {'streak', 'best', 'grantDay', 'grantsToday'};

  Map<String, Object?> toJson() => {
    'streak': streak,
    'best': best,
    'grantDay': grantDay,
    'grantsToday': grantsToday,
  };

  /// Strict: exactly [keys]; counts are non-negative, best ≥ streak.
  static OverchargeState fromJson(Map<String, Object?> json) {
    final got = json.keys.toSet();
    if (got.length != keys.length || !got.containsAll(keys)) {
      throw FormatException('overcharge keys must be $keys', got.toString());
    }
    int count(String key) {
      final v = json[key];
      if (v is! int || v < 0) {
        throw FormatException('overcharge.$key must be a count', v);
      }
      return v;
    }

    final day = json['grantDay'];
    if (day != null && day is! int) {
      throw FormatException('overcharge.grantDay must be a day or null', day);
    }
    final streak = count('streak');
    final best = count('best');
    if (best < streak) {
      throw FormatException('overcharge.best is below the streak', best);
    }
    return OverchargeState(
      streak: streak,
      best: best,
      grantDay: day as int?,
      grantsToday: count('grantsToday'),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is OverchargeState &&
      other.streak == streak &&
      other.best == best &&
      other.grantDay == grantDay &&
      other.grantsToday == grantsToday;

  @override
  int get hashCode => Object.hash(streak, best, grantDay, grantsToday);
}

/// One streak update: the new state and what it means for the player.
final class StreakStep {
  const StreakStep(
    this.state, {
    required this.advanced,
    this.broke = false,
    this.grant,
    this.capped,
  });

  final OverchargeState state;

  /// The streak grew (a qualifying win).
  final bool advanced;

  /// A running streak was lost.
  final bool broke;

  /// The booster granted with this win, if any (granted exactly once:
  /// the step is applied inside the win's settlement).
  final BoosterType? grant;

  /// A grant that today's cap withheld (shown honestly, never faked).
  final BoosterType? capped;
}
