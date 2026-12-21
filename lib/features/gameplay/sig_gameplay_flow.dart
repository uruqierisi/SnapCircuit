import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/features/analytics/analytics_providers.dart';
import 'package:snap_circuit/features/cosmetics/cosmetic_providers.dart';
import 'package:snap_circuit/features/daily/daily_providers.dart';
import 'package:snap_circuit/features/gameplay/player_controller.dart';
import 'package:snap_circuit/features/gameplay/sig_gameplay_screen.dart';
import 'package:snap_circuit/features/gameplay/sig_level_energy.dart';
import 'package:snap_circuit/features/gameplay/tutorial_focus.dart';
import 'package:snap_circuit/features/settings/feedback_provider.dart';
import 'package:snap_circuit/features/settings/preferences_controller.dart';
import 'package:snap_circuit/game/board/board_scene.dart';
import 'package:snap_circuit/game/board/sig_board_game.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';
import 'package:snap_circuit/game/economy/balance_presentation.dart';
import 'package:snap_circuit/game/feel/ohmi_mood.dart';
import 'package:snap_circuit/game/feel/signature_moment.dart';
import 'package:snap_circuit/game/feel/visual_quality.dart';
import 'package:snap_circuit/game/levels/level_definition.dart';
import 'package:snap_circuit/game/levels/level_prestige.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/state/game_session.dart';
import 'package:snap_circuit/game/state/session_phase.dart';
import 'package:snap_circuit/services/audio/sig_feedback.dart';
import 'package:snap_circuit/shared/quality/visual_quality_provider.dart';
import 'package:snap_circuit/shared/signature/sig_victory.dart';
import 'package:snap_circuit/shared/signature/sig_victory_reward.dart';
import 'package:snap_circuit/shared/signature/sig_victory_world.dart';

/// Where the screen is. Every rule lives in [PlayerController]; stages
/// only sequence the presentation of what the engine decided.
enum PlayStage { loading, play, settling, victory, failure, heartLoss, noLives }

/// The production play loop: forwards taps to the engine, then shows the
/// engine's verdict (victory, out of moves) with the Signature sequences.
/// Rewards and life deductions happen in [PlayerController.settle] only,
/// exactly once per attempt.
mixin SigGameplayFlow
    on
        ConsumerState<SigGameplayScreen>,
        TickerProviderStateMixin<SigGameplayScreen> {
  final GlobalKey stackKey = GlobalKey();
  final GlobalKey coinKey = GlobalKey();
  final GlobalKey liftKey = GlobalKey();
  final ValueNotifier<double> clock = ValueNotifier(0);
  final List<Timer> _timers = [];

  late final AnimationController win;
  late final AnimationController fail;
  late final AnimationController heart;
  late final AnimationController lift;
  late final Ticker _ticker;
  late final AppLifecycleListener _lifecycle;
  ProviderSubscription<AsyncValue<PlayerSnapshot>>? _subscription;

  SigBoardGame? game;
  GameSession? shown;
  BoardScene? scene;
  LevelDefinition? level;
  late int levelNumber = widget.level;
  PlayStage stage = PlayStage.loading;
  SettledWin? victory;

  /// The coin counter while a reward is presented (never rolls back).
  final BalanceHold coinHold = BalanceHold();

  /// Phase 18F: a move of this attempt lit three or more devices, the
  /// moments of the shown victory and the streak stage before it.
  bool attemptSurge = false;
  MomentPick? moments;
  int streakBefore = 0;

  /// The Living World milestone this win reached (first clears only).
  WorldStep? worldStep;

  /// Ohmi beside the board (Phase 18F §13).
  OhmiState ohmi = const OhmiState();
  bool paused = false;
  bool liftForFailure = false;

  bool _busy = false;

  /// The tile whose rotation the next presented state animates.
  GridPosition? turning;

  /// The next presented state is a Shuffle: tiles reset with a stagger.
  bool reshuffled = false;
  double lastWin = 0;

  PlayerController get controller =>
      ref.read(playerControllerProvider.notifier);
  SigFeedback get feedback => ref.read(feedbackProvider);
  bool get calm =>
      ref.read(preferencesControllerProvider).reducedMotion ||
      MediaQuery.disableAnimationsOf(context);

  /// Theme + equipped looks + level energy identities, memoised.
  SignaturePalette get palette => energy.palette(
    SignaturePalette.forBrightness(Theme.of(context).brightness),
    ref.read(equippedCosmeticsProvider),
  );
  final SigLevelEnergy energy = SigLevelEnergy();

  @override
  void initState() {
    super.initState();
    win = AnimationController(vsync: this, duration: SigVictoryTimeline.total)
      ..addListener(onWinTick);
    fail = AnimationController(vsync: this, duration: SigMotion.panelIn);
    heart = AnimationController(vsync: this, duration: SigMotion.heartLoss);
    lift = AnimationController(vsync: this, duration: SigMotion.resultLift);
    _ticker = createTicker((e) => clock.value = e.inMicroseconds / 1e6)
      ..start();
    _lifecycle = AppLifecycleListener(
      // Backgrounding never loses the attempt (GDD §8).
      onHide: () => unawaited(controller.flush()),
      onPause: () => unawaited(controller.flush()),
    );
    _subscription = ref.listenManual(
      playerControllerProvider,
      (_, next) => _onPlayer(next.value),
    );
    // Steady decoration yields while frames run long (PERF-004).
    ref.listenManual(visualQualityProvider, (_, q) => game?.decor = _decor);
  }

  bool get _decor => ref.read(visualQualityProvider) == VisualQuality.full;

  bool _opened = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_opened) return;
    _opened = true;
    // The board needs the theme and the screen, so the first state is
    // read here rather than in initState.
    final current = ref.read(playerControllerProvider).value;
    scheduleMicrotask(() => mounted ? _onPlayer(current) : null);
    // The victory art decodes in the background while the player solves,
    // so the panel never pops in (never awaited; a failure only logs).
    for (final prestige in LevelPrestige.values) {
      for (final image in SigVictoryArt.images(prestige)) {
        unawaited(precacheImage(image, context));
      }
    }
  }

  @override
  void dispose() {
    for (final t in _timers) {
      t.cancel();
    }
    _subscription?.close();
    _lifecycle.dispose();
    _ticker.dispose();
    win.dispose();
    fail.dispose();
    heart.dispose();
    lift.dispose();
    clock.dispose();
    super.dispose();
  }

  /// Applies the reduced-motion and theme choices (from the widget build).
  void syncPresentation() {
    final still = calm;
    win.duration = still ? SigMotion.panelIn : SigVictoryTimeline.total;
    lift.duration = still ? Duration.zero : SigMotion.resultLift;
    game
      ?..palette = palette
      ..reducedMotion = still;
  }

  /// Called on every victory-sequence frame (sounds follow the timeline).
  void onWinTick();

  /// Back to the screen below (the menu or map). The screen's own
  /// [PopScope] blocks system back, so this pops explicitly.
  void exit() {
    final nav = Navigator.of(context);
    if (nav.canPop()) nav.pop();
  }

  void later(Duration d, void Function() run) =>
      _timers.add(Timer(d, () => mounted ? run() : null));

  void _onPlayer(PlayerSnapshot? snapshot) {
    if (snapshot == null) return;
    final session = snapshot.player.active;
    if (session == null) {
      if (stage == PlayStage.loading && !_busy) {
        scheduleMicrotask(() => start(levelNumber));
      }
      return;
    }
    _present(session);
    switch (session.phase) {
      case Paused():
        scheduleMicrotask(() => controller.play((s) => s.resume()));
      case Won():
        settleWin(session);
      case OutOfMoves():
        showFailure(session);
      case Failed() || Abandoned():
        // A finished attempt restored from the save: settle, then replay.
        scheduleMicrotask(() => settleThen(session, restart: true));
      case Playing():
        // A recovery (undo, free turn, extra moves) continues the attempt.
        if (stage == PlayStage.failure) _recover();
    }
  }

  void _recover() {
    setState(() {
      stage = PlayStage.play;
      fail.value = 0;
    });
    unawaited(lift.reverse());
    onRecovered(shown?.movesLeft ?? 0);
  }

  /// The attempt continues after Out of Moves with [movesLeft] moves.
  void onRecovered(int movesLeft) {}

  /// A tile the board should highlight for a booster (Hint), if any.
  GridPosition? boosterFocus(GameSession session) => null;

  /// Lets an armed booster (Hammer) take a board tap. True = handled.
  bool interceptTap(GridPosition position) => false;

  /// A tap the engine refused, with its reason.
  void onTapRefused(PlayerRejection reason) {}

  /// The victory sequence finished or was skipped (celebrations).
  void onVictoryShown() {}

  /// Before NEXT leaves a won level: true when a screen opened (no ad).
  Future<bool> beforeBreak() async => false;

  /// Gate before every start, retry, next and replay: true to proceed.
  Future<bool> ensureOnline() async => true;

  /// A new attempt started (booster selections end with the old one).
  void onNewAttempt() {}

  void _present(GameSession session) {
    final def = ref.read(playCampaignProvider)?.byId(session.levelId);
    energy.showLevel(
      session.levelId,
      session.puzzle,
      number: def?.number,
      unlockedLevel: _unlocked ?? 1,
    );
    final next = PuzzleScene(session.puzzle, campaignLevel: def?.number);
    final fresh = shown?.attemptId != session.attemptId;
    final sameLevel = shown?.levelId == session.levelId;
    final g = game;
    if (g == null || (fresh && !sameLevel)) {
      _createGame(next);
    } else if (fresh || reshuffled) {
      g.resetTo(next);
    } else if (!identical(shown, session)) {
      g.show(next, turned: turning);
    }
    turning = null;
    reshuffled = false;
    if (fresh) {
      _resetResults(replay: shown != null && sameLevel);
      ohmi = OhmiState.start(
        clock.value,
        streakStage:
            ref.read(playerControllerProvider).value?.player.overcharge.stage ??
            0,
      );
      onFreshAttempt();
    }
    game?.guide =
        boosterFocus(session) ??
        (def == null || session.movesUsed > 0
            ? null
            : TutorialFocus.cellFor(
                def,
                session.puzzle,
                movesLeft: session.movesLeft,
              ));
    setState(() {
      shown = session;
      scene = next;
      level = def;
      levelNumber = def?.number ?? levelNumber;
    });
  }

  int? get _unlocked =>
      ref.read(playerControllerProvider).value?.player.progress.unlockedLevel;
  void _createGame(BoardScene first) {
    game = SigBoardGame(
      scene: first,
      palette: palette,
      pixelRatio: MediaQuery.devicePixelRatioOf(context),
      reducedMotion: calm,
      tapCue: true,
      onCue: (c) => feedback.play(energy.soundOf(c, game?.connectChannel ?? 0)),
    )..decor = _decor;
  }

  void _resetResults({required bool replay}) {
    win.value = 0;
    lastWin = 0;
    fail.value = 0;
    heart.value = 0;
    unawaited(lift.reverse());
    victory = null;
    moments = null;
    worldStep = null;
    attemptSurge = false;
    coinHold.release();
    paused = false;
    stage = PlayStage.play;
    onNewAttempt();
    if (replay) feedback.play(SigSound.retry);
  }

  /// Whether this screen plays the daily challenge (level 0, Phase 9).
  bool get isChallenge => levelNumber == 0;

  /// Called once a new attempt is on screen (the results mixin greets a
  /// new energy identity).
  void onFreshAttempt() {}

  /// Starts (or restarts) campaign level [number], or the daily challenge
  /// being played for 0.
  Future<void> start(int number) async {
    if (_busy || !mounted) return;
    final challenge = level;
    if (number == 0 && challenge == null) {
      exit();
      return;
    }
    _busy = true;
    try {
      // Internet is required to play (D-067); leaving costs nothing.
      if (!await ensureOnline()) {
        if (mounted) exit();
        return;
      }
      if (!mounted) return;
      final outcome = number == 0 && challenge != null
          ? await controller.startChallenge(challenge)
          : await controller.startLevel(number);
      if (!mounted) return;
      if (outcome case PlayerRejected(:final reason)) {
        _refused(reason, number);
      }
    } on Exception catch (e) {
      report('Could not start the level', e);
    } finally {
      _busy = false;
    }
  }

  /// A refused start: no lives opens the lives screen; a locked level
  /// moves to the player's level. Other refusals change nothing here.
  void _refused(PlayerRejection reason, int number) {
    if (reason == PlayerRejection.noLives) {
      setState(() {
        levelNumber = number;
        stage = PlayStage.noLives;
        victory = null;
      });
      return;
    }
    if (reason != PlayerRejection.levelLocked) return;
    final unlocked = _unlocked;
    if (unlocked != null && unlocked != number) {
      scheduleMicrotask(() => start(unlocked));
    }
  }

  /// Settling and its presentation (SigGameplaySettle).
  void settleWin(GameSession session);
  void showFailure(GameSession session);
  Future<void> settleThen(GameSession session, {required bool restart});
  Future<bool> settleAttempt(GameSession session);

  void report(String message, Exception error) {
    debugPrint('$message: $error');
    track(ref, 'app_error', const {'kind': 'gameplay'});
    if (!mounted) return;
    ScaffoldMessenger.maybeOf(context)
        ?.showSnackBar(SnackBar(content: Text(message)));
  }
}
