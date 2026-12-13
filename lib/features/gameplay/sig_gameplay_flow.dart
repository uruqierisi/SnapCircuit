import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/features/gameplay/player_controller.dart';
import 'package:snap_circuit/features/gameplay/sig_gameplay_screen.dart';
import 'package:snap_circuit/features/gameplay/tutorial_focus.dart';
import 'package:snap_circuit/features/settings/feedback_provider.dart';
import 'package:snap_circuit/features/settings/preferences_controller.dart';
import 'package:snap_circuit/game/board/board_scene.dart';
import 'package:snap_circuit/game/board/sig_board_game.dart';
import 'package:snap_circuit/game/board/sig_energy.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';
import 'package:snap_circuit/game/levels/level_definition.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/state/game_session.dart';
import 'package:snap_circuit/game/state/session_phase.dart';
import 'package:snap_circuit/services/audio/sig_feedback.dart';
import 'package:snap_circuit/services/content/campaign_loader.dart';
import 'package:snap_circuit/shared/signature/sig_victory.dart';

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
  bool paused = false;
  bool liftForFailure = false;

  bool _busy = false;
  String? _settling;
  GridPosition? _turning;
  double lastWin = 0;

  PlayerController get controller =>
      ref.read(playerControllerProvider.notifier);
  SigFeedback get feedback => ref.read(feedbackProvider);
  bool get calm =>
      ref.read(preferencesControllerProvider).reducedMotion ||
      MediaQuery.disableAnimationsOf(context);
  SignaturePalette get palette =>
      SignaturePalette.forBrightness(Theme.of(context).brightness);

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
  }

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
        _settleWin(session);
      case OutOfMoves():
        _showFailure(session);
      case Failed() || Abandoned():
        // A finished attempt restored from the save: settle, then replay.
        scheduleMicrotask(() => _settleThen(session, restart: true));
      case Playing():
        break;
    }
  }

  void _present(GameSession session) {
    final def = ref.read(campaignProvider).value?.byId(session.levelId);
    final next = PuzzleScene(session.puzzle);
    final fresh = shown?.attemptId != session.attemptId;
    final sameLevel = shown?.levelId == session.levelId;
    final g = game;
    if (g == null || (fresh && !sameLevel)) {
      _createGame(next);
    } else if (fresh) {
      g.resetTo(next);
    } else if (!identical(shown, session)) {
      g.show(next, turned: _turning);
    }
    _turning = null;
    if (fresh) _resetResults(replay: shown != null && sameLevel);
    game?.guide = def == null || session.movesUsed > 0
        ? null
        : TutorialFocus.cellFor(
            def,
            session.puzzle,
            movesLeft: session.movesLeft,
          );
    setState(() {
      shown = session;
      scene = next;
      level = def;
      levelNumber = def?.number ?? levelNumber;
    });
  }

  void _createGame(BoardScene first) {
    game = SigBoardGame(
      scene: first,
      palette: palette,
      pixelRatio: MediaQuery.devicePixelRatioOf(context),
      reducedMotion: calm,
      tapCue: true,
      onCue: (c) => feedback.play(switch (c) {
        SigCue.connect => SigSound.connect,
        SigCue.junction => SigSound.junction,
        SigCue.deviceOn => SigSound.deviceOn,
        SigCue.disconnect => SigSound.disconnect,
        SigCue.wrong => SigSound.wrong,
      }),
    );
  }

  void _resetResults({required bool replay}) {
    win.value = 0;
    lastWin = 0;
    fail.value = 0;
    heart.value = 0;
    unawaited(lift.reverse());
    victory = null;
    paused = false;
    stage = PlayStage.play;
    if (replay) feedback.play(SigSound.retry);
  }

  /// Starts (or restarts) campaign level [number].
  Future<void> start(int number) async {
    if (_busy || !mounted) return;
    _busy = true;
    try {
      final outcome = await controller.startLevel(number);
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

  void _refused(PlayerRejection reason, int number) {
    switch (reason) {
      case PlayerRejection.noLives:
        setState(() {
          levelNumber = number;
          stage = PlayStage.noLives;
          victory = null;
        });
      case PlayerRejection.levelLocked:
        final unlocked = ref
            .read(playerControllerProvider)
            .value
            ?.player
            .progress
            .unlockedLevel;
        if (unlocked != null && unlocked != number) {
          scheduleMicrotask(() => start(unlocked));
        }
      case PlayerRejection.attemptInProgress ||
          PlayerRejection.staleAttempt ||
          PlayerRejection.nothingToSettle:
        break;
    }
  }

  /// Touch-down: the tile under the finger sinks at once.
  void pressAt(Offset point) {
    final g = game;
    if (g == null || stage != PlayStage.play || paused) return;
    final p = g.tileAt(point);
    if (p == null) return;
    g.press(p);
    feedback.play(SigSound.tap);
  }

  void releasePress() => game?.release();

  void tapAt(Offset point) {
    final g = game;
    if (g == null || stage != PlayStage.play || paused) return;
    final p = g.tileAt(point);
    if (p == null) return;
    _turning = p;
    final result = controller.play((s) => s.rotate(p));
    _turning = null;
    switch (result) {
      case SessionAccepted():
        feedback.play(SigSound.rotate);
        later(SigMotion.rotate * 0.8, () => feedback.play(SigSound.snap));
      case SessionRejected():
        g
          ..release()
          ..refuse(p);
        feedback.play(SigSound.invalid);
      case null:
        g.release();
    }
  }

  void _afterSettle(double extra, void Function() run) {
    final g = game;
    final wait = calm || g == null
        ? 0.0
        : g.settleIn + SigMotion.rotate.inMicroseconds / 1e6 + extra;
    later(Duration(microseconds: (wait * 1e6).round()), run);
  }

  void _settleWin(GameSession session) {
    if (_settling == session.attemptId) return;
    _settling = session.attemptId;
    stage = PlayStage.settling;
    // Saved at once; shown when the energy has arrived.
    final saved = controller.settle();
    _afterSettle(0.15, () {
      game?.celebrate();
      later(calm ? Duration.zero : SigMotion.celebrate, () async {
        try {
          final outcome = await saved;
          if (!mounted) return;
          if (outcome case PlayerUpdated(settlement: final SettledWin w)) {
            setState(() {
              victory = w;
              stage = PlayStage.victory;
              liftForFailure = false;
            });
            unawaited(lift.forward());
            unawaited(win.forward(from: 0));
          }
        } on Exception catch (e) {
          _settling = null;
          report('Could not save your win', e);
        }
      });
    });
  }

  void _showFailure(GameSession session) {
    if (stage != PlayStage.play) return;
    stage = PlayStage.settling;
    _afterSettle(0.35, () {
      setState(() {
        stage = PlayStage.failure;
        liftForFailure = true;
      });
      feedback.play(SigSound.failure);
      unawaited(lift.forward());
      unawaited(fail.forward(from: 0));
    });
  }

  Future<void> _settleThen(GameSession session, {required bool restart}) async {
    if (await settleAttempt(session) && restart && mounted) {
      await start(levelNumber);
    }
  }

  Future<bool> settleAttempt(GameSession session) async {
    if (_settling == session.attemptId) return false;
    _settling = session.attemptId;
    try {
      await controller.settle();
      return mounted;
    } on Exception catch (e) {
      _settling = null;
      report('Could not save progress', e);
      return false;
    }
  }

  void report(String message, Exception error) {
    debugPrint('$message: $error');
    if (!mounted) return;
    ScaffoldMessenger.maybeOf(context)
        ?.showSnackBar(SnackBar(content: Text(message)));
  }
}
