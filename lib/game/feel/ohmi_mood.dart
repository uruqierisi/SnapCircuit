import 'package:snap_circuit/game/feel/connection_tier.dart';

/// How Ohmi feels during play (Phase 18F §13). The renderer maps each
/// mood to a pose, an eye expression and where Ohmi looks.
enum OhmiMood {
  /// Hovering, blinking, glancing around.
  idle,

  /// The player has been still a while: Ohmi studies the board (never
  /// hinting at a tile).
  thinking,

  /// A good connection: eyes brighten, a small nod.
  pleased,

  /// Several devices came on at once: a short delighted hop.
  delighted,

  /// Few moves left: a concerned look at the moves counter.
  worried,

  /// Solved on the very last move: surprise, then relief.
  surprised,

  /// On an OVERCHARGE streak of three or more: more energy at rest.
  energized,
}

/// What happened in play that Ohmi may react to.
sealed class OhmiCue {
  const OhmiCue();
}

/// An accepted move and what it connected.
final class OhmiMove extends OhmiCue {
  const OhmiMove(this.tier, {required this.movesLeft, required this.budget});

  final ConnectionTier tier;
  final int movesLeft;
  final int budget;
}

/// The level was solved with [movesLeft] moves to spare.
final class OhmiSolved extends OhmiCue {
  const OhmiSolved({required this.movesLeft});

  final int movesLeft;
}

/// A new energy identity appears on the board for the first time.
final class OhmiDiscovery extends OhmiCue {
  const OhmiDiscovery();
}

/// Ohmi's state: a pure value, advanced with [react] and [at]. Reactions
/// are short and spaced by cooldowns so Ohmi never interrupts play.
final class OhmiState {
  const OhmiState({
    this.mood = OhmiMood.idle,
    this.until = 0,
    this.quietUntil = 0,
    this.lastInput = 0,
    this.worried = false,
    this.streakStage = 0,
  });

  /// A new attempt (with the OVERCHARGE stage it starts on).
  factory OhmiState.start(double now, {int streakStage = 0}) => OhmiState(
    mood: streakStage >= energizedStage ? OhmiMood.energized : OhmiMood.idle,
    lastInput: now,
    streakStage: streakStage,
  );

  /// Seconds without input before Ohmi studies the board.
  static const double thinkAfter = 8;

  /// How long a reaction lasts, and the quiet time after a small one.
  static const double reaction = 1.6;
  static const double cooldown = 4;

  /// The OVERCHARGE stage from which Ohmi is energized at rest.
  static const int energizedStage = 3;

  /// Moves left at which Ohmi starts to worry (never above 20 % of the
  /// level's budget, never below 2).
  static int lowMoves(int budget) => (budget * 0.2).round().clamp(2, 5);

  final OhmiMood mood;

  /// When the current reaction ends (seconds).
  final double until;

  /// No small reaction before this time.
  final double quietUntil;
  final double lastInput;

  /// Few moves are left (persists until the attempt ends).
  final bool worried;
  final int streakStage;

  OhmiMood get _rest => worried
      ? OhmiMood.worried
      : streakStage >= energizedStage
      ? OhmiMood.energized
      : OhmiMood.idle;

  OhmiState _copy({
    OhmiMood? mood,
    double? until,
    double? quietUntil,
    double? lastInput,
    bool? worried,
  }) => OhmiState(
    mood: mood ?? this.mood,
    until: until ?? this.until,
    quietUntil: quietUntil ?? this.quietUntil,
    lastInput: lastInput ?? this.lastInput,
    worried: worried ?? this.worried,
    streakStage: streakStage,
  );

  /// Reacts to [cue] at [now] (seconds).
  OhmiState react(OhmiCue cue, double now) => switch (cue) {
    OhmiMove(:final tier, :final movesLeft, :final budget) => _move(
      tier,
      worried: movesLeft <= lowMoves(budget),
      now: now,
    ),
    // A solve always shows, cooldown or not; the last-move surprise lasts
    // a little longer before the relief of the victory.
    OhmiSolved(:final movesLeft) => _copy(
      mood: movesLeft == 0 ? OhmiMood.surprised : OhmiMood.delighted,
      until: now + (movesLeft == 0 ? reaction * 1.5 : reaction),
      lastInput: now,
      worried: false,
    ),
    // Wide-eyed at a new energy, then back to idle before the first move.
    OhmiDiscovery() => _copy(mood: OhmiMood.surprised, until: now + reaction),
  };

  OhmiState _move(
    ConnectionTier tier, {
    required bool worried,
    required double now,
  }) {
    final big = tier == ConnectionTier.multi;
    final next = _copy(lastInput: now, worried: worried);
    if (big) {
      return next._copy(
        mood: OhmiMood.delighted,
        until: now + reaction,
        quietUntil: now + cooldown,
      );
    }
    if (tier == ConnectionTier.long && now >= quietUntil) {
      return next._copy(
        mood: OhmiMood.pleased,
        until: now + reaction,
        quietUntil: now + cooldown,
      );
    }
    // Nothing worth a reaction: settle back (thinking ends on input).
    final busy = now < until && mood != OhmiMood.thinking;
    return busy ? next : next._copy(mood: next._rest);
  }

  /// The state at [now]: reactions end, long stillness turns to thinking.
  OhmiState at(double now) {
    if (now < until) return this;
    final still = now - lastInput >= thinkAfter;
    final rest = still && !worried ? OhmiMood.thinking : _rest;
    return rest == mood ? this : _copy(mood: rest);
  }

  @override
  bool operator ==(Object other) =>
      other is OhmiState &&
      other.mood == mood &&
      other.until == until &&
      other.quietUntil == quietUntil &&
      other.lastInput == lastInput &&
      other.worried == worried &&
      other.streakStage == streakStage;

  @override
  int get hashCode =>
      Object.hash(mood, until, quietUntil, lastInput, worried, streakStage);
}
