/// Why a player-level command was refused. Nothing changes on refusal.
enum PlayerRejection {
  /// The level does not exist or is still locked.
  levelLocked,

  /// No life available to start a level.
  noLives,

  /// Another attempt is still active: resume or leave it, or settle it
  /// when it has finished.
  attemptInProgress,

  /// The session does not belong to the active attempt.
  staleAttempt,

  /// There is no finished attempt to settle.
  nothingToSettle,

  /// The event is not running (or its grace period is over), or the
  /// milestone is not reached yet.
  eventUnavailable,

  /// This Energy Crate was already opened.
  crateOpened,

  /// This rewarded-ad reward was already paid (duplicate callback).
  adRewardUsed,

  /// Today's rewarded ads are used up, or the placement does not apply.
  adUnavailable,

  /// The booster is not unlocked on this level, or disabled by it.
  boosterLocked,

  /// No free use, owned booster or enough coins to pay for it.
  boosterUnaffordable,

  /// A store pack would take the inventory past its cap.
  inventoryFull,

  /// Lives are already full: a refill would buy nothing.
  livesFull,

  /// The badge device has not been collected yet.
  badgeLocked,

  /// The Journey Rewards node is not reached yet, or holds no reward.
  journeyLocked,

  /// The Journey Rewards node was already claimed (or predates it).
  journeyClaimed,

  /// Today's Power Spin is used (or the clock moved back before it).
  spinUsed,

  /// The purchase's transaction was delivered before (Phase 12).
  purchaseDelivered,

  /// The purchase lacks acceptable verification; nothing is granted.
  purchaseUnverified,

  /// The store reported a product this version does not offer.
  purchaseUnknown,

  /// A restore found no owned product that is not already applied.
  nothingToRestore,

  /// Today's daily reward is already claimed (or the clock moved back
  /// before the last claim).
  dailyClaimed,

  /// Today's daily challenge reward was already paid.
  challengeDone,

  /// The booster has nothing useful to do now (nothing is charged).
  boosterNotApplicable,

  /// The tile tap was refused (locked, fixed, no moves, wrong phase).
  moveRefused,

  /// The cosmetic is unknown or its level (or world) is not reached yet.
  cosmeticLocked,

  /// The cosmetic is already owned (a repeated buy charges nothing).
  cosmeticOwned,

  /// Not enough coins for the cosmetic.
  cosmeticUnaffordable,

  /// Only owned cosmetics can be equipped.
  cosmeticNotOwned,
}
