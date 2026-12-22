/// What the HUD and the Out of Moves panel show while Retry spends a life
/// (Phase 18F.1 §7).
///
/// Retry saves the failed attempt asynchronously, so the saved lives count
/// changes at an arbitrary frame of the transition. Reading it mid-way made
/// the panel say "5 of 5 left afterwards" for a moment. The display is
/// therefore taken from one snapshot captured when Retry is tapped and
/// never reads the save until the level restarts.
final class RetryLifeDisplay {
  /// [before] is the lives count when Retry was tapped; [costsLife] is
  /// false for the daily challenge, whose retry is free.
  const RetryLifeDisplay({required this.before, required this.costsLife});

  final int before;
  final bool costsLife;

  /// Lives once the retry is paid.
  int get after => costsLife && before > 0 ? before - 1 : before;

  /// The panel keeps describing the retry being paid: its hearts and the
  /// "N of M left afterwards" line stay on [before] (the panel's own crack
  /// animation shows the spent heart).
  int get panelLives => before;

  /// The HUD count at crack progress [crack] (0…1): [before] while the
  /// heart cracks, [after] once it has broken. Never above [before].
  int hudCount(double crack) => crack >= 1 ? after : before;
}
