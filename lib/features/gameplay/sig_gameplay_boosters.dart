import 'dart:async';

import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/features/daily/daily_providers.dart';
import 'package:snap_circuit/features/gameplay/booster_solver.dart';
import 'package:snap_circuit/features/gameplay/player_controller.dart';
import 'package:snap_circuit/features/gameplay/sig_gameplay_flow.dart';
import 'package:snap_circuit/game/boosters/booster_planner.dart';
import 'package:snap_circuit/game/boosters/booster_type.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';
import 'package:snap_circuit/game/progression/player_boosters.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/state/game_session.dart';
import 'package:snap_circuit/services/audio/sig_feedback.dart';
import 'package:snap_circuit/shared/signature/booster_label.dart';
import 'package:snap_circuit/shared/signature/sig_boosters.dart';

/// The five boosters in play (GDD §12). Every rule and payment lives in
/// [PlayerBoosters]; this mixin only selects, waits for the background
/// solver, forwards the request and explains refusals. Nothing is charged
/// for a refused, stale or useless request.
mixin SigGameplayBoosters on SigGameplayFlow {
  /// Hammer is armed: the next board tap picks its tile.
  bool hammerArmed = false;

  /// The booster waiting for the background solver, if any.
  BoosterType? computing;

  HintAdvice? _hint;
  Board? _hintTarget;
  Board? _target;
  Board? _targetFor;
  String? _note;
  Timer? _noteTimer;

  PlayerState? get _player => ref.read(playerControllerProvider).value?.player;

  bool get _live => stage == PlayStage.play && !paused;

  /// The tray as the engine sees it now.
  List<SigTool> tools() {
    final player = _player;
    final campaign = ref.read(playCampaignProvider);
    final config = ref.read(economyConfigProvider);
    return [
      for (final b in BoosterType.values)
        if (player == null || campaign == null)
          SigTool(b, state: SigToolState.unavailable)
        else
          _tool(b, player.access(b, campaign, config), player),
    ];
  }

  SigTool _tool(BoosterType b, BoosterAccess access, PlayerState player) {
    // No attempt (the win is settled, a celebration plays): the engine
    // reports "locked", but the tray must not show unlock levels then.
    if (player.active == null) {
      return SigTool(b, state: SigToolState.resting);
    }
    final armed =
        (b == BoosterType.hammer && hammerArmed) ||
        (b == BoosterType.freeTurn && (player.active?.freeTurnArmed ?? false));
    final price = ref.read(economyConfigProvider).boosterCost(b);
    return switch (access) {
      BoosterLocked(:final unlockLevel) => SigTool(
        b,
        state: SigToolState.unavailable,
        unlockAt: unlockLevel,
      ),
      _ when computing == b => SigTool(b, state: SigToolState.activating),
      _ when armed => SigTool(b, state: SigToolState.selected),
      BoosterFree(:final remaining) => SigTool(b, count: remaining, free: true),
      BoosterOwned(:final count) => SigTool(b, count: count),
      BoosterForCoins(:final affordable) => SigTool(
        b,
        state: SigToolState.empty,
        price: price,
        affordable: affordable,
      ),
    };
  }

  /// The instruction above the tray: an armed booster, a short note, or
  /// the one-line tutorial on the level where a booster unlocks.
  String? trayTag() {
    if (hammerArmed) return 'HAMMER · TAP A WRONG TILE · TAP HAMMER TO CANCEL';
    if (shown?.freeTurnArmed ?? false) {
      return 'FREE TURN · YOUR NEXT TURN COSTS NO MOVE';
    }
    final note = _note;
    if (note != null) return note;
    final s = shown;
    if (s == null || s.movesUsed > 0 || stage != PlayStage.play) return null;
    final unlocks = ref.read(economyConfigProvider).boosterUnlockLevels;
    for (final b in BoosterType.values) {
      if (unlocks[b] == levelNumber) {
        return 'NEW · ${SigTool.describe(b)}'.toUpperCase();
      }
    }
    return null;
  }

  void onBooster(BoosterType b) {
    if (!_live || _lockedNote(b)) return;
    switch (b) {
      case BoosterType.undo:
        _undo();
      case BoosterType.hint:
        unawaited(_useHint());
      case BoosterType.hammer:
        _toggleHammer();
      case BoosterType.freeTurn:
        _toggleFreeTurn();
      case BoosterType.shuffle:
        _shuffle();
    }
  }

  @override
  GridPosition? boosterFocus(GameSession session) {
    final hint = _hint;
    final target = _hintTarget;
    if (hint == null || target == null) return null;
    final now = session.puzzle.board.tileAt(hint.position).ports;
    if (now == target.tileAt(hint.position).ports) {
      _hint = null;
      return null;
    }
    return hint.position;
  }

  @override
  bool interceptTap(GridPosition position) {
    if (!hammerArmed) return false;
    final target = _target;
    if (target == null || _targetFor != shown?.puzzle.board) {
      feedback.play(SigSound.invalid);
      return true;
    }
    turning = position;
    final out = controller.act(
      (p, c, cfg, now) => p.useHammer(position, target, c, cfg, nowMs: now),
    );
    turning = null;
    switch (out) {
      case PlayerUpdated():
        setState(() => hammerArmed = false);
        _applied();
      case PlayerRejected(reason: PlayerRejection.boosterNotApplicable):
        game?.refuse(position);
        feedback.play(SigSound.invalid);
        _say('THAT TILE IS ALREADY RIGHT · PICK A WRONG ONE');
      case PlayerRejected(:final reason):
        setState(() => hammerArmed = false);
        _explain(reason);
      case null:
        break;
    }
    return true;
  }

  @override
  void onTapRefused(PlayerRejection reason) {
    if (reason != PlayerRejection.boosterUnaffordable) return;
    controller.act((p, _, _, _) => p.disarmFreeTurn());
    _say('NOT ENOUGH COINS · FREE TURN CANCELLED');
  }

  @override
  void onNewAttempt() {
    hammerArmed = false;
    computing = null;
    _hint = null;
    _hintTarget = null;
    _target = null;
    _targetFor = null;
  }

  /// Out of Moves recovery (GDD §8), offered by the failure panel.
  void recoverWith(BoosterType? b) {
    if (stage != PlayStage.failure || paused) return;
    final PlayerOutcome? out = switch (b) {
      null => controller.act(
        (p, _, cfg, now) => p.buyExtraMoves(cfg, nowMs: now),
      ),
      BoosterType.undo => controller.act(
        (p, c, cfg, now) => p.undoMove(c, cfg, nowMs: now),
      ),
      BoosterType.freeTurn => controller.act(
        (p, c, cfg, _) => p.armFreeTurn(c, cfg),
      ),
      _ => null,
    };
    if (out is PlayerUpdated) {
      _applied();
    } else if (out case PlayerRejected(:final reason)) {
      _explain(reason);
    }
  }

  void _undo() {
    final out = controller.act(
      (p, c, cfg, now) => p.undoMove(c, cfg, nowMs: now),
    );
    _report(out, nothing: 'NOTHING TO UNDO · NOTHING CHARGED');
  }

  void _shuffle() {
    reshuffled = true;
    final out = controller.act(
      (p, c, cfg, now) => p.useShuffle(c, cfg, nowMs: now),
    );
    if (out is! PlayerUpdated) reshuffled = false;
    _report(out, nothing: 'NO SHUFFLE FITS YOUR MOVES · NOTHING CHARGED');
  }

  void _toggleFreeTurn() {
    final armed = shown?.freeTurnArmed ?? false;
    final out = controller.act(
      (p, c, cfg, _) => armed ? p.disarmFreeTurn() : p.armFreeTurn(c, cfg),
    );
    if (out is PlayerUpdated) {
      feedback.play(armed ? SigSound.ui : SigSound.booster);
      setState(() {});
    } else if (out case PlayerRejected(:final reason)) {
      _explain(reason);
    }
  }

  void _toggleHammer() {
    if (hammerArmed) {
      setState(() => hammerArmed = false);
      feedback.play(SigSound.ui);
      return;
    }
    if (!_usable(BoosterType.hammer)) return;
    setState(() {
      hammerArmed = true;
      computing = BoosterType.hammer;
    });
    feedback.play(SigSound.ui);
    unawaited(
      _solution().then((_) {
        if (mounted && computing == BoosterType.hammer) {
          setState(() => computing = null);
        }
      }),
    );
  }

  Future<void> _useHint() async {
    if (computing != null) return;
    final shownHint = _hint;
    final session = shown;
    if (shownHint != null && session != null && boosterFocus(session) != null) {
      // The current hint still applies: show it again, never charge twice.
      _sayHint(shownHint);
      return;
    }
    if (!_usable(BoosterType.hint)) return;
    setState(() => computing = BoosterType.hint);
    final target = await _solution();
    if (!mounted) return;
    setState(() => computing = null);
    final live = _player?.active;
    final advice = live == null || target == null
        ? null
        : BoosterPlanner.hint(live.puzzle, target);
    if (advice == null || target == null || !_live) {
      _say('NO HINT RIGHT NOW · NOTHING CHARGED');
      return;
    }
    _hint = advice;
    _hintTarget = target;
    final out = controller.act(
      (p, c, cfg, now) => p.useHint(advice, target, c, cfg, nowMs: now),
    );
    if (out is PlayerUpdated) {
      _applied();
      _sayHint(advice);
    } else {
      _hint = null;
      _hintTarget = null;
      if (out case PlayerRejected(:final reason)) _explain(reason);
    }
  }

  /// A verified solution for the live board: the bounded background
  /// solve, or the stored witness. Null if the board changed meanwhile.
  Future<Board?> _solution() async {
    final session = shown;
    final def = level;
    if (session == null || def == null) return null;
    final board = session.puzzle.board;
    if (_targetFor == board && _target != null) return _target;
    final solved = await ref.read(boosterSolverProvider)(session.puzzle);
    if (!mounted) return null;
    final live = _player?.active;
    if (live == null ||
        live.attemptId != session.attemptId ||
        live.puzzle.board != board) {
      return null;
    }
    _target = BoosterPlanner.targetFor(
      session.puzzle,
      witness: def.solution.board,
      solved: solved,
    );
    _targetFor = board;
    return _target;
  }

  void _sayHint(HintAdvice advice) => _say(
    'HINT · TURN THE GLOWING TILE '
    '${advice.turns == 1 ? 'ONCE' : '${advice.turns} TIMES'}',
  );

  /// Explains a locked booster; true when [b] is locked here.
  bool _lockedNote(BoosterType b) {
    final player = _player;
    final campaign = ref.read(playCampaignProvider);
    if (player == null || campaign == null) return true;
    final access = player.access(b, campaign, ref.read(economyConfigProvider));
    if (access case BoosterLocked(:final unlockLevel)) {
      feedback.play(SigSound.invalid);
      _say('${b.label.toUpperCase()} UNLOCKS AT LEVEL $unlockLevel');
      return true;
    }
    return false;
  }

  bool _usable(BoosterType b) {
    final player = _player;
    final campaign = ref.read(playCampaignProvider);
    if (player == null || campaign == null) return false;
    switch (player.access(b, campaign, ref.read(economyConfigProvider))) {
      case BoosterLocked(:final unlockLevel):
        _say('${b.label.toUpperCase()} UNLOCKS AT LEVEL $unlockLevel');
        return false;
      case BoosterForCoins(affordable: false, :final cost):
        _say('NOT ENOUGH COINS · ${b.label.toUpperCase()} COSTS $cost');
        return false;
      case _:
        return true;
    }
  }

  void _report(PlayerOutcome? out, {required String nothing}) {
    switch (out) {
      case PlayerUpdated():
        _applied();
      case PlayerRejected(reason: PlayerRejection.boosterNotApplicable):
        feedback.play(SigSound.invalid);
        _say(nothing);
      case PlayerRejected(:final reason):
        _explain(reason);
      case null:
        break;
    }
  }

  /// A recovery took effect (also used by rewarded-ad recovery).
  void recovered() => _applied();

  /// Shows [text] in the booster note line for a moment.
  void note(String? text) => _say(text);

  void _applied() {
    feedback.play(SigSound.booster);
    setState(() => _note = null);
  }

  void _explain(PlayerRejection reason) {
    feedback.play(SigSound.invalid);
    _say(switch (reason) {
      PlayerRejection.boosterLocked => 'NOT AVAILABLE ON THIS LEVEL',
      PlayerRejection.boosterUnaffordable => 'NOT ENOUGH COINS',
      _ => 'NOT AVAILABLE RIGHT NOW · NOTHING CHARGED',
    });
  }

  void _say(String? text) {
    _noteTimer?.cancel();
    if (!mounted) return;
    setState(() => _note = text);
    if (text == null) return;
    _noteTimer = Timer(SigMotion.note, () {
      if (mounted) setState(() => _note = null);
    });
  }

  @override
  void dispose() {
    _noteTimer?.cancel();
    super.dispose();
  }
}
