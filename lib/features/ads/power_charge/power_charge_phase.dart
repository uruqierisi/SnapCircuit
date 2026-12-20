/// What the POWER CHARGE screen is doing (Phase 18E, owner brief §10).
enum PowerChargePhase {
  /// A video can be requested (the chambers that remain are shown).
  ready,

  /// Waiting for the ad provider to load a video.
  loading,

  /// The video is on screen (the ad provider owns the display).
  showing,

  /// The video finished; the reward is being saved.
  rewardPending,

  /// The reward is saved; energy runs into the next chamber.
  charging,

  /// Every chamber is charged today.
  complete,

  /// No video could be loaded (no fill, provider error).
  unavailable,

  /// No connection, so no video could load.
  offline,

  /// The app went to the background (or was interrupted) during the
  /// video: nothing was paid.
  interrupted,

  /// The player closed the video early: nothing was paid.
  cancelled,

  /// The reward could not be saved (for example, already paid).
  failed;

  /// Whether the player may request a video in this phase.
  bool get canWatch => switch (this) {
    ready ||
    unavailable ||
    offline ||
    interrupted ||
    cancelled ||
    failed => true,
    loading || showing || rewardPending || charging || complete => false,
  };

  /// Whether a video or a payment is under way (closing waits for it).
  bool get busy => switch (this) {
    loading || showing || rewardPending || charging => true,
    _ => false,
  };

  /// The status line shown above the button, or null for none.
  String? get message => switch (this) {
    ready || charging || showing => null,
    loading => 'Loading video…',
    rewardPending => 'Charging…',
    complete => 'Generator fully charged! Come back tomorrow.',
    unavailable => 'No video available right now. Try again later.',
    offline => 'You are offline. Connect to watch a video.',
    interrupted => 'The video was interrupted. No reward this time.',
    cancelled => 'Video closed early. Watch to the end to charge.',
    failed => 'Something went wrong. No reward was taken.',
  };
}

/// How one request for a Power Charge video ended.
enum PowerChargeWatch {
  /// Watched to the end and paid.
  rewarded,

  /// Closed early.
  cancelled,

  /// Interrupted (backgrounded, call).
  interrupted,

  /// No connection.
  offline,

  /// Nothing to show.
  unavailable,

  /// Completed, but the payment was refused (duplicate, day complete).
  refused;

  /// The screen phase this result leads to.
  PowerChargePhase get phase => switch (this) {
    rewarded => PowerChargePhase.charging,
    cancelled => PowerChargePhase.cancelled,
    interrupted => PowerChargePhase.interrupted,
    offline => PowerChargePhase.offline,
    unavailable => PowerChargePhase.unavailable,
    refused => PowerChargePhase.failed,
  };
}
