import 'package:flutter/material.dart';

import 'package:snap_circuit/app/theme/app_typography.dart';
import 'package:snap_circuit/app/theme/snap_colors.dart';
import 'package:snap_circuit/app/theme/tokens/dimensions.dart';
import 'package:snap_circuit/features/gameplay/widgets/hud_icons.dart';
import 'package:snap_circuit/features/gameplay/widgets/hud_lives.dart';
import 'package:snap_circuit/game/board/device_painter.dart';
import 'package:snap_circuit/game/board/power_view.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';
import 'package:snap_circuit/game/state/game_session.dart';

/// Compact top HUD (DESIGN_SYSTEM §6): one row with restart, lives, the
/// level, coins and the theme switch, then the device objective and the
/// moves counter. The board starts right below it.
class GameplayHud extends StatelessWidget {
  const GameplayHud({
    required this.levelNumber,
    required this.lives,
    required this.maxLives,
    required this.coins,
    required this.session,
    required this.power,
    required this.onRestart,
    required this.onToggleTheme,
    this.coinIconKey,
    super.key,
  });

  static const Key movesKey = Key('hud.moves');
  static const Key devicesKey = Key('hud.devices');
  static const Key restartKey = Key('hud.restart');
  static const Key themeKey = Key('hud.theme');

  final int levelNumber;
  final int lives;
  final int maxLives;
  final int coins;
  final GameSession? session;
  final PowerView? power;
  final VoidCallback? onRestart;
  final VoidCallback onToggleTheme;

  /// Marks the coin icon, the target of the victory coin flight.
  final Key? coinIconKey;

  @override
  Widget build(BuildContext context) {
    final c = context.snapColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.fromLTRB(Space.lg, Space.xs, Space.lg, 0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              _RoundButton(
                key: restartKey,
                icon: Icons.replay_rounded,
                tooltip: 'Restart level',
                onPressed: onRestart,
              ),
              const SizedBox(width: Space.sm),
              Expanded(
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: HudLives(lives: lives, max: maxLives),
                  ),
                ),
              ),
              Semantics(
                label: 'Level $levelNumber',
                excludeSemantics: true,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'LEVEL',
                      style: AppTypography.hudLabel.copyWith(
                        color: c.textMuted,
                        height: 1,
                      ),
                    ),
                    Text(
                      '$levelNumber',
                      style: AppTypography.numeral.copyWith(
                        color: c.textPrimary,
                        fontSize: HudTokens.levelNumeral,
                        height: 1.05,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: _Coins(coins: coins, iconKey: coinIconKey),
                  ),
                ),
              ),
              const SizedBox(width: Space.sm),
              _RoundButton(
                key: themeKey,
                icon: isDark
                    ? Icons.light_mode_rounded
                    : Icons.dark_mode_rounded,
                tooltip: isDark
                    ? 'Switch to Light Mode'
                    : 'Switch to Dark Mode',
                onPressed: onToggleTheme,
              ),
            ],
          ),
          const SizedBox(height: Space.sm),
          _Objectives(session: session, power: power),
        ],
      ),
    );
  }

  /// "1,250": thousands separators.
  static String grouped(int n) {
    final s = '$n';
    final out = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) out.write(',');
      out.write(s[i]);
    }
    return out.toString();
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    super.key,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.snapColors;
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      iconSize: HudTokens.icon,
      style: IconButton.styleFrom(
        backgroundColor: c.surfaceRaised,
        foregroundColor: c.textPrimary,
        disabledForegroundColor: c.textMuted.withValues(alpha: 0.4),
        minimumSize: const Size.square(LayoutTokens.minTouchTarget),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.button * 2),
        ),
      ),
      icon: Icon(icon),
    );
  }
}

class _Objectives extends StatelessWidget {
  const _Objectives({required this.session, required this.power});

  final GameSession? session;
  final PowerView? power;

  @override
  Widget build(BuildContext context) {
    final c = context.snapColors;
    final s = session;
    final receivers = s?.puzzle.receivers ?? const <Receiver>[];
    bool on(Receiver r) => power?.receivers[r.id] == ReceiverState.powered;
    final powered = receivers.where(on).length;
    final left = s?.movesLeft ?? 0;
    final budget = s?.moveBudget ?? 1;
    final low = left <= 3;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            flex: 3,
            child: Semantics(
              key: GameplayHud.devicesKey,
              label: '$powered of ${receivers.length} devices powered',
              excludeSemantics: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      // Large text and narrow screens scale the label down
                      // instead of overflowing.
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: AlignmentDirectional.centerStart,
                          child: Text(
                            'POWER DEVICES',
                            style: AppTypography.hudLabel.copyWith(
                              color: c.textMuted,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: Space.xs),
                      Text(
                        '$powered/${receivers.length}',
                        style: AppTypography.numeral.copyWith(
                          fontSize: HudTokens.countNumeral,
                          color: c.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: Space.xs),
                  Wrap(
                    spacing: Space.xs,
                    runSpacing: Space.xs,
                    children: [
                      for (final r in receivers)
                        TerminalIcon(
                          art: DeviceArt(r.kind),
                          channel: r.channel.value,
                          powered: on(r),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: Space.lg),
          Expanded(
            flex: 2,
            child: Semantics(
              key: GameplayHud.movesKey,
              label: '$left moves left',
              excludeSemantics: true,
              child: Column(
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      'MOVES LEFT',
                      style: AppTypography.hudLabel.copyWith(
                        color: c.textMuted,
                      ),
                    ),
                  ),
                  AnimatedSwitcher(
                    duration: Motion.snap,
                    transitionBuilder: (child, a) => ScaleTransition(
                      scale: Tween(
                        begin: HudTokens.counterPop,
                        end: 1.0,
                      ).animate(a),
                      child: FadeTransition(opacity: a, child: child),
                    ),
                    child: Text(
                      '$left',
                      key: ValueKey(left),
                      style: AppTypography.numeral.copyWith(
                        fontSize: HudTokens.movesNumeral,
                        color: low ? c.danger : c.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(height: Space.xs),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(Radii.chip),
                    child: LinearProgressIndicator(
                      value: (left / budget).clamp(0, 1),
                      minHeight: HudTokens.progressHeight,
                      color: low ? c.danger : c.primary,
                      backgroundColor: c.border,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The coin balance; it rolls to a new value instead of jumping.
class _Coins extends StatelessWidget {
  const _Coins({required this.coins, required this.iconKey});

  final int coins;
  final Key? iconKey;

  @override
  Widget build(BuildContext context) {
    final c = context.snapColors;
    return Semantics(
      label: '$coins coins',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CoinIcon(key: iconKey),
          const SizedBox(width: Space.xs),
          TweenAnimationBuilder<int>(
            tween: IntTween(end: coins),
            duration: Motion.resolve(
              Motion.emphasized,
              reduceMotion: MediaQuery.disableAnimationsOf(context),
            ),
            builder: (context, value, _) => Text(
              GameplayHud.grouped(value),
              style: AppTypography.numeral.copyWith(
                fontSize: HudTokens.coinNumeral,
                color: c.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
