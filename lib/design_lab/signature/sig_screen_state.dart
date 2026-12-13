import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/design_lab/art/glyphs.dart';
import 'package:snap_circuit/design_lab/board/lab_scene.dart';
import 'package:snap_circuit/design_lab/signature/sig_board_game.dart';
import 'package:snap_circuit/design_lab/signature/sig_boosters.dart';
import 'package:snap_circuit/design_lab/signature/sig_energy.dart';
import 'package:snap_circuit/design_lab/signature/sig_failure.dart';
import 'package:snap_circuit/design_lab/signature/sig_feedback.dart';
import 'package:snap_circuit/design_lab/signature/sig_hud.dart';
import 'package:snap_circuit/design_lab/signature/sig_layers.dart';
import 'package:snap_circuit/design_lab/signature/sig_result_lift.dart';
import 'package:snap_circuit/design_lab/signature/sig_screen.dart';
import 'package:snap_circuit/design_lab/signature/sig_victory.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';

/// Which result state a preview starts in.
enum SigOverlay { none, victory, failure, heartLoss }

/// Where the play loop is.
enum SigPhase { play, settling, victory, failure, heartLoss }

/// The Concept D play loop: taps, refusals, the victory sequence, failure,
/// heart loss and retry. Pure presentation over [LabScene] (the real
/// engine); lives and coins are local preview values.
mixin SigPlay on State<SigScreen>, TickerProviderStateMixin<SigScreen> {
  final GlobalKey stackKey = GlobalKey();
  final GlobalKey coinKey = GlobalKey();
  final ValueNotifier<double> clock = ValueNotifier(0);
  final List<Timer> timers = [];

  late final SigBoardGame game;
  late final AnimationController win;
  late final AnimationController fail;
  late final AnimationController heart;

  /// Result lift (0 board in place … 1 board above the result panel).
  late final AnimationController lift;
  final GlobalKey liftKey = GlobalKey();

  /// Whether the panel the board makes room for is the failure panel.
  bool _liftForFailure = false;
  late final Ticker _ticker;

  late LabScene scene;
  late int lives;
  SigPhase phase = SigPhase.play;

  /// Booster shown as selected (visual preview only; no booster rules).
  LabBooster? armed;
  ({LabBooster booster, double at})? _fired;
  double _lastWin = 0;

  SigFeedback? get feedback => widget.feedback;
  bool get _calm => widget.reducedMotion;

  @override
  void initState() {
    super.initState();
    scene = widget.scene;
    lives = widget.lives;
    game = SigBoardGame(
      scene: scene,
      palette: widget.palette,
      pixelRatio: WidgetsBinding
          .instance
          .platformDispatcher
          .views
          .first
          .devicePixelRatio,
      reducedMotion: _calm,
      guide: widget.guide ?? scene.tutorialCell,
      tapCue: widget.guide == null && scene.tutorialCell != null,
      onCue: cue,
    )..selected = widget.selected;
    win = AnimationController(
      vsync: this,
      duration: _calm ? SigMotion.panelIn : SigVictoryTimeline.total,
    )..addListener(_winBeats);
    fail = AnimationController(vsync: this, duration: SigMotion.panelIn);
    heart = AnimationController(vsync: this, duration: SigMotion.heartLoss);
    lift = AnimationController(
      vsync: this,
      duration: _calm ? Duration.zero : SigMotion.resultLift,
    );
    _ticker = createTicker((e) => clock.value = e.inMicroseconds / 1e6)
      ..start();
    switch (widget.overlay) {
      case SigOverlay.none:
        break;
      case SigOverlay.victory:
        phase = SigPhase.victory;
        win.value = 1;
        lift.value = 1;
        _lastWin = 1;
        game.celebrate();
      case SigOverlay.failure:
        phase = SigPhase.failure;
        fail.value = 1;
        lift.value = 1;
        _liftForFailure = true;
      case SigOverlay.heartLoss:
        phase = SigPhase.heartLoss;
        fail.value = 1;
        lift.value = 1;
        _liftForFailure = true;
        heart.value = widget.heartLoss;
    }
  }

  @override
  void didUpdateWidget(SigScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    game
      ..palette = widget.palette
      ..reducedMotion = _calm;
  }

  @override
  void dispose() {
    for (final t in timers) {
      t.cancel();
    }
    _ticker.dispose();
    win.dispose();
    fail.dispose();
    heart.dispose();
    lift.dispose();
    clock.dispose();
    super.dispose();
  }

  void later(Duration d, void Function() run) =>
      timers.add(Timer(d, () => mounted ? run() : null));

  void cue(SigCue c) => feedback?.play(switch (c) {
    SigCue.connect => SigSound.connect,
    SigCue.junction => SigSound.junction,
    SigCue.deviceOn => SigSound.deviceOn,
    SigCue.disconnect => SigSound.disconnect,
    SigCue.wrong => SigSound.wrong,
  });

  int get stars => scene.solved
      ? scene.level.stars.starsFor(scene.movesUsed).clamp(1, 3)
      : 0;

  /// First-clear reward from the real economy (the lab has no save, so it
  /// always previews a first clear).
  int get reward => stars == 0
      ? 0
      : EconomyConfig.standard.winReward(stars: stars, previousBest: 0);

  List<SigGoal> goals() => [
    for (final r in scene.puzzle.receivers)
      if (r.required)
        (
          device: LabScene.deviceOf(r.kind),
          channel: r.channel.value,
          powered: scene.analysis.receiverState(r.id) == ReceiverState.powered,
        ),
  ];

  SigHudData hudData() {
    final cracking = phase == SigPhase.heartLoss;
    final flown = phase == SigPhase.victory
        ? SigCoinFlight.arrived(
            SigVictoryTimeline.phase(
              win.value,
              SigVictoryTimeline.coinStart,
              SigVictoryTimeline.coinEnd,
            ),
            7,
          )
        : 0.0;
    return SigHudData(
      level: scene.level.number,
      lives: cracking ? lives - 1 : lives,
      heartLoss: cracking ? heart.value : 0,
      coins: widget.coins + (reward * flown).round(),
      movesLeft: scene.movesLeft,
      moveBudget: scene.level.moveBudget,
      goals: goals(),
    );
  }

  String? captionText() {
    if (phase != SigPhase.play) return null;
    final a = armed;
    if (a != null) return boosterHint(a);
    return widget.caption ?? scene.tutorialText;
  }

  /// What each booster does (GDD §12), as the selection caption says it.
  static String boosterHint(LabBooster b) => SigTool.describe(b);

  /// The tray with the preview selection and activation states applied.
  List<SigTool> trayTools() {
    final fired = _fired;
    final now = clock.value;
    return [
      for (final t in widget.tools ?? const <SigTool>[])
        if (fired != null && fired.booster == t.booster && now - fired.at < 0.6)
          SigTool(t.booster, state: SigToolState.activating, count: t.count)
        else if (t.booster == armed)
          SigTool(t.booster, state: SigToolState.selected, count: t.count)
        else
          t,
    ];
  }

  void toggleBooster(LabBooster b) {
    if (phase != SigPhase.play) return;
    final tool = (widget.tools ?? const <SigTool>[]).where(
      (t) => t.booster == b,
    );
    if (tool.isEmpty || tool.first.state == SigToolState.unavailable) {
      feedback?.play(SigSound.invalid);
      return;
    }
    feedback?.play(SigSound.booster);
    setState(() => armed = armed == b ? null : b);
  }

  Offset? coinTarget() {
    final box = coinKey.currentContext?.findRenderObject();
    final stack = stackKey.currentContext?.findRenderObject();
    if (box is! RenderBox || stack is! RenderBox || !box.hasSize) return null;
    return box.localToGlobal(Offset(13, box.size.height / 2), ancestor: stack);
  }

  /// The board transform for the result state: the assembly moves above
  /// the panel. [area] is the board area's size, [below] the screen height
  /// under its top and [inset] the bottom safe-area inset.
  Matrix4 liftTransform(Size area, double below, double inset) {
    if (lift.value <= 0) return Matrix4.identity();
    final assembly = SigBoardGame.layoutFor(
      scene,
      area.width,
      area.height,
    ).assembly;
    final panel = _liftForFailure
        ? SigFailure.panelHeight
        : SigVictory.panelHeight + SigVictory.starOverhang;
    final to = SigResultLift.target(assembly, below - panel - inset);
    return SigResultLift.transform(assembly, to, lift.value);
  }

  /// Touch-down: the tile under the finger sinks at once.
  void pressAt(Offset point) {
    if (phase != SigPhase.play) return;
    final p = game.tileAt(point);
    if (p == null) return;
    game.press(p);
    feedback?.play(SigSound.tap);
  }

  void releasePress() => game.release();

  void tapAt(Offset point) {
    if (phase != SigPhase.play) return;
    final p = game.tileAt(point);
    if (p == null) return;
    final a = armed;
    if (a != null) {
      _fired = (booster: a, at: clock.value);
      armed = null;
    }
    final next = scene.movesLeft > 0 ? scene.tap(p) : scene;
    if (identical(next, scene)) {
      game
        ..release()
        ..refuse(p);
      feedback?.play(SigSound.invalid);
      return;
    }
    feedback?.play(SigSound.rotate);
    later(SigMotion.rotate * 0.8, () => feedback?.play(SigSound.snap));
    game.show(next, turned: p);
    setState(() => scene = next);
    if (next.solved) {
      phase = SigPhase.settling;
      _afterSettle(0.15, () {
        game.celebrate();
        later(_calm ? Duration.zero : SigMotion.celebrate, () {
          setState(() => phase = SigPhase.victory);
          _liftForFailure = false;
          unawaited(lift.forward());
          unawaited(win.forward(from: 0));
        });
      });
    } else if (next.movesLeft <= 0) {
      phase = SigPhase.settling;
      _afterSettle(0.35, () {
        setState(() => phase = SigPhase.failure);
        _liftForFailure = true;
        feedback?.play(SigSound.failure);
        unawaited(lift.forward());
        unawaited(fail.forward(from: 0));
      });
    }
  }

  void _afterSettle(double extra, void Function() run) {
    final wait = _calm
        ? 0.0
        : game.settleIn + SigMotion.rotate.inMicroseconds / 1e6 + extra;
    later(Duration(microseconds: (wait * 1e6).round()), run);
  }

  void _winBeats() {
    final t = win.value;
    bool crossed(double at) => _lastWin < at && t >= at;
    if (crossed(0.01)) feedback?.play(SigSound.victory);
    for (var i = 0; i < stars; i++) {
      if (crossed(
        SigVictoryTimeline.starStart(i) + SigVictoryTimeline.starLength * 0.6,
      )) {
        feedback?.play(SigSound.star);
      }
    }
    final before = SigCoinFlight.arrived(
      SigVictoryTimeline.phase(
        _lastWin,
        SigVictoryTimeline.coinStart,
        SigVictoryTimeline.coinEnd,
      ),
      7,
    );
    final now = SigCoinFlight.arrived(
      SigVictoryTimeline.phase(
        t,
        SigVictoryTimeline.coinStart,
        SigVictoryTimeline.coinEnd,
      ),
      7,
    );
    if (now > before && reward > 0) feedback?.play(SigSound.coin);
    _lastWin = t;
  }

  /// Jumps straight to the end of the victory sequence.
  void skipVictory() {
    if (win.isAnimating) {
      _lastWin = 1;
      win.value = 1;
    }
  }

  /// Replay: back to the start board.
  void restart() {
    win.value = 0;
    _lastWin = 0;
    fail.value = 0;
    unawaited(lift.reverse());
    final start = LabScene.start(scene.level);
    game
      ..resetTo(start)
      ..guide = start.tutorialCell;
    setState(() {
      scene = start;
      phase = SigPhase.play;
    });
    feedback?.play(SigSound.retry);
  }

  /// Retry after Out of Moves: the heart cracks (the life is consumed
  /// here, in preview state only), then the board drains and resets.
  void retry() {
    if (lives <= 0 || phase != SigPhase.failure) return;
    setState(() => phase = SigPhase.heartLoss);
    feedback?.play(SigSound.heartLoss);
    unawaited(
      heart.forward(from: 0).then((_) {
        if (!mounted) return;
        lives -= 1;
        heart.value = 0;
        restart();
      }),
    );
  }
}
