import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:snap_circuit/app/theme/app_typography.dart';

/// Geometry of Concept D (fractions of the tile width unless noted).
abstract final class SigGeometry {
  /// Corner radius, inside the 8–12 % band.
  static const double tileRadius = 0.10;

  /// Gap between neighbouring tiles.
  static const double gap = 0.06;

  /// Tray padding around the grid (thin: the board, not its frame, is the
  /// hero).
  static const double trayPad = 0.075;

  /// Conductor recess and conductor widths (constant on every tile).
  static const double groove = 0.20;
  static const double trace = 0.075;

  /// Lit conductor: casing, energy band and white-hot core.
  static const double litCasing = 0.21;
  static const double litBand = 0.135;
  static const double litCore = 0.05;

  /// Side-wall depth of a tile module (subtle).
  static const double bevel = 0.035;

  /// Chamfer of a corner trace (45° bend, as on a circuit board).
  static const double chamfer = 0.19;

  /// Edge connector finger: width along the edge, depth into the tile.
  static const double finger = 0.24;
  static const double fingerDepth = 0.075;

  /// Board frame target as a fraction of usable width (brief: 85–90 %).
  static const double boardWidth = 0.89;

  /// Board frame share below which side devices shrink before the board.
  static const double boardWidthFloor = 0.86;

  /// Device box relative to the tile, and its limits in dp.
  static const double device = 0.8;
  static const double deviceMin = 40;
  static const double deviceMax = 72;

  /// Device centre beyond the frame edge, and its visual half-extent, as
  /// fractions of the device box. The inner edge overlaps only the tray
  /// padding, never a tile.
  static const double deviceSeat = 0.34;
  static const double deviceHalf = 0.5;

  /// Screen margin around the assembly, in dp.
  static const double margin = 2;

  /// Vertical placement of the board in its area (0 top … 1 bottom):
  /// slightly high, close to the HUD and objective it belongs with.
  static const double boardAlign = 0.3;
}

/// Motion of Concept D.
abstract final class SigMotion {
  /// Quarter turn: immediate start, smooth deceleration, a small magnetic
  /// overshoot (≈ 2 %) and an exact settle.
  static const Duration rotate = Duration(milliseconds: 150);

  /// How long a booster note stays above the tray.
  static const Duration note = Duration(milliseconds: 2600);

  /// How long the save-recovery notice stays on Home (it also has OK).
  static const Duration saveNotice = Duration(seconds: 12);

  /// Press feedback on touch-down.
  static const Duration press = Duration(milliseconds: 90);

  /// Energy front speed through the circuit.
  static const Duration perTile = Duration(milliseconds: 62);

  /// Travelling pulses along powered conductors: one tile per beat.
  static const Duration pulse = Duration(milliseconds: 150);

  /// Life of a junction or arrival spark.
  static const Duration spark = Duration(milliseconds: 340);

  /// Flash when a port connects or disconnects.
  static const Duration connect = Duration(milliseconds: 280);

  /// Refusal shake on a locked tile.
  static const Duration shake = Duration(milliseconds: 260);

  /// Victory sequence steps.
  static const Duration celebrate = Duration(milliseconds: 480);
  static const Duration starStep = Duration(milliseconds: 210);
  static const Duration coinFlight = Duration(milliseconds: 760);
  static const Duration panelIn = Duration(milliseconds: 320);

  /// From Light Mode into a dark cinematic scene: the light screen dims
  /// under a navy veil, then the scene fades in (Phase 18D Part 2).
  static const Duration cinematicIn = Duration(milliseconds: 620);

  /// Coin counter rolling up to a new balance after a reward lands.
  static const Duration coinRoll = Duration(milliseconds: 620);

  /// Energy Crate: shake, lid burst and contents rising.
  static const Duration crateOpen = Duration(milliseconds: 1100);

  // Phase 18B reward machines. Totals stay inside the owner's targets:
  // spin 3.5–5 s, purchase 1.2–2.2 s, crates 1.5–4 s by tier.

  /// One reward item rising out of its machine, and the gap between items.
  static const Duration rewardItem = Duration(milliseconds: 460);
  static const Duration rewardStagger = Duration(milliseconds: 120);

  /// Collected items travelling to their counters.
  static const Duration rewardCollect = Duration(milliseconds: 560);

  /// The Power Spin generator (Phase 18C timeline): Ohmi starts it and
  /// energy runs up the conduits (charge), the rotor accelerates, runs
  /// and decelerates (turn), settles; the winning face lights
  /// (highlight) and the prize is drawn out onto the plinth (extract).
  static const Duration spinCharge = Duration(milliseconds: 800);
  static const Duration spinTurn = Duration(milliseconds: 3300);
  static const Duration spinSettle = Duration(milliseconds: 300);
  static const Duration spinHighlight = Duration(milliseconds: 300);
  static const Duration spinExtract = Duration(milliseconds: 700);

  /// A short state change in a scene (a chip bump, a label swap).
  static const Duration quick = Duration(milliseconds: 180);

  /// The idle energy lap around the rim and reactor breath.
  static const Duration spinIdle = Duration(milliseconds: 2800);

  /// Store: the card press, and the purchase celebration.
  static const Duration storeSelect = Duration(milliseconds: 260);
  static const Duration purchaseCelebration = Duration(milliseconds: 1500);

  /// The Workshop delivery after a purchase (Phase 18C, 1.5–2.5 s).
  static const Duration purchaseDelivery = Duration(milliseconds: 2100);

  /// Crate timeline (charge → unlock → open), per tier, without the wait
  /// for the player's tap.
  static const Duration crateEntrance = Duration(milliseconds: 520);

  /// A reward reveal ignores taps this long after it appears and after a
  /// skip (Phase 18F.1 §16): a quick double tap on OPEN CRATE must not
  /// skip the reveal and collect in one gesture.
  static const Duration revealTapGuard = Duration(milliseconds: 450);
  static const Duration crateSpark = Duration(milliseconds: 1250);
  static const Duration crateCharge = Duration(milliseconds: 1700);
  static const Duration crateSurge = Duration(milliseconds: 2300);

  /// One loop of the shine that sweeps across the primary action.
  static const Duration shine = Duration(milliseconds: 3600);

  /// Board lift that reserves room for a result panel.
  static const Duration resultLift = Duration(milliseconds: 420);

  /// Heart crack.
  static const Duration heartLoss = Duration(milliseconds: 900);

  /// Out of Moves recovered (Phase 18C Part 2): energy flies to the moves
  /// counter, which charges and shows what was gained.
  static const Duration movesGain = Duration(milliseconds: 1100);

  /// How long PURCHASE SUCCESSFUL stays after the last item lands before
  /// the delivery returns to the store by itself (a tap returns sooner).
  static const Duration deliveryHold = Duration(milliseconds: 1400);

  /// The Journey pylon charging base to top before a Claim All bursts.
  static const Duration pylonCharge = Duration(milliseconds: 1000);

  /// One low-moves warning ring (3, 2, 1 moves left, Phase 18D).
  static const Duration countdownPulse = Duration(milliseconds: 560);

  /// Tiles turning back to the start on retry, and their stagger.
  static const Duration reset = Duration(milliseconds: 320);
  static const Duration resetStagger = Duration(milliseconds: 14);

  /// Whole victory sequence, from the final snap to NEXT LEVEL.
  static const Duration victory = Duration(milliseconds: 2400);

  /// The cinematic startup (D-062): studio title, circuit traces, the
  /// logo reveal and a short hold, as one timeline.
  static const Duration intro = Duration(milliseconds: 1800);

  /// The fade from the intro into the Home hub.
  static const Duration introExit = Duration(milliseconds: 420);

  /// Reduced motion: how long each still frame (studio, logo) shows.
  static const Duration introStill = Duration(milliseconds: 650);

  /// Ohmi the mascot (Phase 18): one blink, the first blink, glance and
  /// pointing gesture after appearing, how long a pose is held after a
  /// gesture or a tap, and one hover cycle.
  static const Duration mascotBlink = Duration(milliseconds: 150);
  static const Duration mascotFirstBlink = Duration(milliseconds: 2200);
  static const Duration mascotFirstGlance = Duration(milliseconds: 3400);
  static const Duration mascotFirstPoint = Duration(seconds: 11);
  static const Duration mascotPoint = Duration(milliseconds: 2200);
  static const Duration mascotCheer = Duration(milliseconds: 1600);
  static const Duration mascotHover = Duration(milliseconds: 2400);

  /// Home left alone this long and Ohmi dozes off (Phase 18D).
  static const Duration mascotDrowsy = Duration(seconds: 45);

  /// Charge-bar fill of the design lab's legacy splash (not in production).
  static const Duration splash = Duration(milliseconds: 900);

  /// Hub tab change (cross-fade between Home, Levels and Devices).
  static const Duration tab = Duration(milliseconds: 220);

  /// Map "back to my level" scroll.
  static const Duration scrollTo = Duration(milliseconds: 560);

  /// One lap of a pulse around the Home Hub power field.
  static const Duration fieldLap = Duration(milliseconds: 4200);

  /// Refresh of visible countdowns (next life, daily reset).
  static const Duration countdownTick = Duration(seconds: 1);

  /// Turn curve: fast out, gentle magnetic overshoot, exact rest.
  static const Curve turnCurve = Cubic(0.22, 1.0, 0.36, 1.06);
  static const Curve outCurve = Curves.easeOutCubic;
  static const Curve popCurve = Curves.easeOutBack;
}

/// Type of Concept D. Barlow Condensed for numbers and headlines, Space
/// Grotesk for everything read as text (the approved foundation).
abstract final class SigType {
  static const TextStyle movesNumber = TextStyle(
    fontFamily: FontFamilies.display,
    fontWeight: FontWeight.w700,
    fontSize: 38,
    height: 1,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  static const TextStyle levelNumber = TextStyle(
    fontFamily: FontFamilies.display,
    fontWeight: FontWeight.w700,
    fontSize: 56,
    height: 0.95,
    letterSpacing: 0.5,
  );

  static const TextStyle headline = TextStyle(
    fontFamily: FontFamilies.display,
    fontWeight: FontWeight.w700,
    fontSize: 40,
    height: 1,
    letterSpacing: 1.2,
  );

  /// Card and section titles over illustrated art (Phase 18).
  static const TextStyle title = TextStyle(
    fontFamily: FontFamilies.display,
    fontWeight: FontWeight.w700,
    fontSize: 20,
    height: 1.05,
    letterSpacing: 0.8,
  );

  static const TextStyle counter = TextStyle(
    fontFamily: FontFamilies.display,
    fontWeight: FontWeight.w700,
    fontSize: 22,
    height: 1,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  static const TextStyle label = TextStyle(
    fontFamily: FontFamilies.body,
    fontWeight: FontWeight.w700,
    fontSize: 10.5,
    letterSpacing: 1.1,
  );

  static const TextStyle body = TextStyle(
    fontFamily: FontFamilies.body,
    fontSize: 14,
    height: 1.3,
  );

  static const TextStyle button = TextStyle(
    fontFamily: FontFamilies.display,
    fontWeight: FontWeight.w700,
    fontSize: 22,
    letterSpacing: 1,
  );
}

/// Radii of Concept D chrome, in dp.
abstract final class SigRadii {
  static const double panel = 18;
  static const double button = 16;
  static const double chip = 10;
  static const double tool = 18;
  static const double bar = 26;
  static const double sheet = 28;
}
