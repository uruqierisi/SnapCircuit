import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:snap_circuit/app/theme/board_style.dart';
import 'package:snap_circuit/app/theme/snap_colors.dart';
import 'package:snap_circuit/app/theme/tokens/dimensions.dart';
import 'package:snap_circuit/features/gameplay/player_controller.dart';
import 'package:snap_circuit/features/gameplay/tutorial_captions.dart';
import 'package:snap_circuit/features/gameplay/tutorial_focus.dart';
import 'package:snap_circuit/features/gameplay/widgets/board_view.dart';
import 'package:snap_circuit/features/gameplay/widgets/coin_flight.dart';
import 'package:snap_circuit/features/gameplay/widgets/gameplay_column.dart';
import 'package:snap_circuit/features/gameplay/widgets/gameplay_hud.dart';
import 'package:snap_circuit/features/gameplay/widgets/no_lives_view.dart';
import 'package:snap_circuit/features/gameplay/widgets/restart_dialog.dart';
import 'package:snap_circuit/features/gameplay/widgets/result_panels.dart';
import 'package:snap_circuit/features/settings/theme_mode_controller.dart';
import 'package:snap_circuit/game/board/circuit_board_game.dart';
import 'package:snap_circuit/game/board/power_view.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/state/game_session.dart';
import 'package:snap_circuit/game/state/session_phase.dart';
import 'package:snap_circuit/game/state/session_rejection.dart';
import 'package:snap_circuit/services/content/campaign_loader.dart';

/// The playable board (Phase 5). Resumes the saved attempt, otherwise opens
/// [startLevel] (default: the highest unlocked level). All rules run in
/// [PlayerController]; this screen renders and forwards input.
class GameplayScreen extends ConsumerStatefulWidget {
  const GameplayScreen({this.startLevel, super.key});

  final int? startLevel;

  @override
  ConsumerState<GameplayScreen> createState() => _GameplayScreenState();
}

class _GameplayScreenState extends ConsumerState<GameplayScreen> {
  late final CircuitBoardGame _game = CircuitBoardGame(
    style: BoardStyle.light,
    onTileTap: _tap,
  );
  late final AppLifecycleListener _lifecycle;
  ProviderSubscription<AsyncValue<PlayerSnapshot>>? _subscription;

  int? _levelNumber;
  SettledWin? _victory;
  bool _busy = false;
  bool _noLives = false;
  bool _reduceMotion = false;
  String? _settling;
  bool _settleInFlight = false;

  /// The last attempt shown, kept on screen behind the victory panel.
  GameSession? _shown;

  /// Coins already saved but still "in flight" to the HUD balance: the HUD
  /// shows balance minus this until the flight lands (display only).
  int _pendingCoins = 0;
  (Offset, Offset)? _flight;
  // The HUD coin, the reward coin and the stack the flight is drawn in.
  final GlobalKey _hudCoinKey = GlobalKey();
  final GlobalKey _rewardCoinKey = GlobalKey();
  final GlobalKey _overlayKey = GlobalKey();
  final TutorialGuideTracker _guide = TutorialGuideTracker();

  PlayerController get _controller =>
      ref.read(playerControllerProvider.notifier);

  @override
  void initState() {
    super.initState();
    _game.onGuideTapped = () => setState(_guide.markDone);
    _lifecycle = AppLifecycleListener(
      // Backgrounding never loses the attempt (GDD §8).
      onHide: () => unawaited(_controller.flush()),
      onPause: () => unawaited(_controller.flush()),
    );
    _subscription = ref.listenManual(
      playerControllerProvider,
      (_, next) => _onPlayer(next.value),
      fireImmediately: true,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    _game
      ..style = BoardStyle.forBrightness(Theme.of(context).brightness)
      ..reduceMotion = _reduceMotion;
  }

  @override
  void dispose() {
    _subscription?.close();
    _lifecycle.dispose();
    super.dispose();
  }

  SessionRejection? _tap(GridPosition cell) {
    final result = _controller.play((s) => s.rotate(cell));
    return switch (result) {
      SessionRejected(:final reason) => reason,
      SessionAccepted() || null => null,
    };
  }

  int? _numberOf(String levelId) =>
      ref.read(campaignProvider).value?.byId(levelId)?.number;

  void _onPlayer(PlayerSnapshot? snapshot) {
    if (snapshot == null) return;
    final session = snapshot.player.active;
    if (session == null) {
      if (!_busy && _victory == null && !_noLives && !_settleInFlight) {
        final target =
            _levelNumber ??
            widget.startLevel ??
            snapshot.player.progress.unlockedLevel;
        scheduleMicrotask(() => _start(target));
      }
      return;
    }
    _levelNumber = _numberOf(session.levelId) ?? _levelNumber;
    _shown = session;
    _game.present(session);
    _guide.update(
      session,
      ref.read(campaignProvider).value?.byId(session.levelId),
      _game.guide,
    );
    switch (session.phase) {
      case Paused():
        scheduleMicrotask(() => _controller.play((s) => s.resume()));
      case Won():
        _settleWin(session);
      case Failed() || Abandoned():
        scheduleMicrotask(() => _settleAndRestart(session));
      case Playing() || OutOfMoves():
        break;
    }
  }

  /// The victory card revealed its stars: once the card has settled, fly
  /// the coins to the balance (display only; they were saved already).
  void _flyCoins() {
    final wait = Motion.resolve(Motion.standard, reduceMotion: _reduceMotion);
    unawaited(
      Future<void>.delayed(wait, () {
        if (!mounted || _victory == null || _flight != null) return;
        final flight = CoinFlight.measure(
          layer: _overlayKey,
          from: _rewardCoinKey,
          to: _hudCoinKey,
        );
        setState(() {
          final skip = _pendingCoins == 0 || _reduceMotion || flight == null;
          if (skip) _pendingCoins = 0;
          _flight = skip ? null : flight;
        });
      }),
    );
  }

  Future<void> _start(int level) async {
    if (_busy || !mounted) return;
    setState(() => _busy = true);
    try {
      final outcome = await _controller.startLevel(level);
      if (outcome case PlayerRejected(:final reason)) {
        _handleStartRefusal(reason, level);
      }
    } on Exception catch (e) {
      _report('Could not start the level', e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _handleStartRefusal(PlayerRejection reason, int level) {
    switch (reason) {
      case PlayerRejection.noLives:
        _levelNumber = level;
        setState(() => _noLives = true);
      case PlayerRejection.levelLocked:
        final unlocked = ref
            .read(playerControllerProvider)
            .value
            ?.player
            .progress
            .unlockedLevel;
        if (unlocked != null && unlocked != level) {
          _levelNumber = unlocked;
          scheduleMicrotask(() => _start(unlocked));
        }
      case _:
        break;
    }
  }

  void _settleWin(GameSession session) {
    if (_settling == session.attemptId) return;
    _settling = session.attemptId;
    _game.celebrate();
    // Let the final rotation and power sweep play before the panel.
    final wait = Motion.resolve(Motion.reward, reduceMotion: _reduceMotion);
    _settleInFlight = true;
    unawaited(
      Future<void>.delayed(wait, () async {
        try {
          final outcome = await _controller.settle();
          if (!mounted) return;
          if (outcome case PlayerUpdated(settlement: final SettledWin win)) {
            setState(() {
              _victory = win;
              _pendingCoins = win.coins;
            });
          }
        } on Exception catch (e) {
          _settling = null;
          _report('Could not save your win', e);
        } finally {
          _settleInFlight = false;
        }
      }),
    );
  }

  Future<void> _settleAndRestart(GameSession session) async {
    if (_settling == session.attemptId) return;
    _settling = session.attemptId;
    final level = _numberOf(session.levelId);
    _settleInFlight = true;
    try {
      await _controller.settle();
    } on Exception catch (e) {
      _settling = null;
      _report('Could not save progress', e);
      return;
    } finally {
      _settleInFlight = false;
    }
    if (level != null) await _start(level);
  }

  void _next() {
    final campaign = ref.read(campaignProvider).value;
    final next = (_levelNumber ?? 1) + 1;
    final last = campaign?.levels.length ?? next - 1;
    _clearVictory();
    unawaited(_start(next <= last ? next : next - 1));
  }

  void _clearVictory() => setState(() {
    _victory = null;
    _pendingCoins = 0;
    _flight = null;
  });

  void _replay() {
    _clearVictory();
    unawaited(_start(_levelNumber ?? 1));
  }

  Future<void> _restart(GameSession session) async {
    if (session.meaningfulAction) {
      final ok = await confirmRestart(context);
      if (!ok || !mounted) return;
    }
    _controller.play((s) => s.leave());
  }

  void _report(String message, Exception error) {
    debugPrint('$message: $error');
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final snapshot = ref.watch(playerControllerProvider);
    final c = context.snapColors;
    return Scaffold(
      backgroundColor: c.background,
      body: switch (snapshot) {
        AsyncData(:final value) => _content(value),
        AsyncError(:final error) => Center(
          child: Text('Could not load the game.\n$error'),
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }

  Widget _content(PlayerSnapshot snapshot) {
    final player = snapshot.player;
    final active = player.active;
    // Behind the victory card the finished board stays visible.
    final session = active ?? (_victory != null ? _shown : null);
    final power = session == null
        ? null
        : PowerView.of(session.puzzle, session.analysis);
    final config = ref.read(economyConfigProvider);
    final level = session == null
        ? null
        : ref.read(campaignProvider).value?.byId(session.levelId);
    final caption = session != null && session.movesUsed == 0 && !_guide.done
        ? TutorialCaptions.forKey(level?.tutorial)
        : null;
    final receivers = session?.puzzle.receivers ?? const <Receiver>[];
    return Stack(
      key: _overlayKey,
      children: [
        GameplayColumn(
          hud: GameplayHud(
            levelNumber: _levelNumber ?? player.progress.unlockedLevel,
            lives: player.lives.count,
            maxLives: config.maxLives,
            coins: player.wallet.balance - _pendingCoins,
            coinIconKey: _hudCoinKey,
            session: session,
            power: power,
            onRestart: active != null && active.phase is Playing
                ? () => unawaited(_restart(active))
                : null,
            onToggleTheme: () => ref
                .read(themeModeControllerProvider.notifier)
                .toggle(Theme.of(context).brightness),
          ),
          board: BoardView(
            game: _game,
            session: session,
            power: power,
            caption: caption,
          ),
        ),
        if (active != null && active.phase is OutOfMoves)
          Positioned.fill(
            child: OutOfMovesPanel(
              devices: receivers,
              powered: {
                for (final r in receivers)
                  if (power?.receivers[r.id] == ReceiverState.powered) r.id,
              },
              lives: player.lives.count,
              onRetry: () => _controller.play((s) => s.finalizeFailure()),
            ),
          ),
        if (_victory case final win?)
          Positioned.fill(
            child: VictoryPanel(
              stars: win.stars,
              coins: win.coins,
              devices: [
                for (final r in receivers)
                  if (r.required) r,
              ],
              movesUsed: session?.movesUsed ?? 0,
              moveBudget: session?.moveBudget ?? 0,
              coinKey: _rewardCoinKey,
              onRevealed: _flyCoins,
              onNext: _next,
              onReplay: _replay,
            ),
          ),
        if (_flight case (final from, final to))
          Positioned.fill(
            child: CoinFlight(
              from: from,
              to: to,
              count: _pendingCoins,
              onArrived: () => setState(() {
                _pendingCoins = 0;
                _flight = null;
              }),
            ),
          ),
        if (_noLives && active == null)
          Positioned.fill(
            child: NoLivesView(
              player: player,
              onPlay: () {
                setState(() => _noLives = false);
                unawaited(_start(_levelNumber ?? 1));
              },
            ),
          ),
      ],
    );
  }
}
