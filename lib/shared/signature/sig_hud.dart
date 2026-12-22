import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/game/board/sig_device_art.dart';
import 'package:snap_circuit/shared/signature/sig_device_strip.dart';
import 'package:snap_circuit/shared/signature/sig_icons.dart';
import 'package:snap_circuit/shared/signature/sig_ink.dart';
import 'package:snap_circuit/shared/signature/sig_moves_emblem.dart';
import 'package:snap_circuit/shared/signature/sig_pressable.dart';
import 'package:snap_circuit/shared/signature/sig_widgets.dart';

/// One device of the level objective.
typedef SigGoal = ({DeviceModel device, int channel, bool powered});

/// Everything the Concept D HUD shows.
final class SigHudData {
  const SigHudData({
    required this.level,
    required this.lives,
    required this.coins,
    required this.movesLeft,
    required this.moveBudget,
    required this.goals,
    this.maxLives = 5,
    this.heartLoss = 0,
    this.movesCharge = 0,
    this.movesGained = 0,
  });

  /// Recovered moves arriving at the counter (see `SigMovesEmblem`).
  final double movesCharge;
  final int movesGained;

  final int level;
  final int lives;
  final int maxLives;
  final int coins;
  final int movesLeft;
  final int moveBudget;
  final List<SigGoal> goals;

  /// 0…1 crack of the heart being lost. Drawing only: the count shown is
  /// always [lives] as given (Phase 18F.1: the caller holds it steady
  /// through the whole retry, see `RetryLifeDisplay`).
  final double heartLoss;
}

/// Concept D HUD: one top line (pause, level, lives, coins) on the
/// background itself, and one game line (moves emblem, objective).
class SigHud extends StatelessWidget {
  const SigHud({
    required this.palette,
    required this.data,
    this.time = 0,
    this.coinKey,
    this.movesKey,
    this.onPause,
    super.key,
  });

  /// Marks the moves counter so recovered moves can fly to it.
  final GlobalKey? movesKey;

  final SignaturePalette palette;
  final SigHudData data;
  final double time;

  /// Opens the pause panel; null shows the button inert (previews).
  final VoidCallback? onPause;

  /// Marks the coin counter so coin rewards can fly to it.
  final GlobalKey? coinKey;

  static const double height = 128;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return SizedBox(
      height: height,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Column(
          children: [
            SizedBox(
              height: 46,
              child: Row(
                children: [
                  _RoundButton(palette: p, label: 'Pause', onTap: onPause),
                  const SizedBox(width: 12),
                  _Level(palette: p, level: data.level),
                  const Spacer(),
                  _Hearts(palette: p, data: data),
                  const SizedBox(width: 18),
                  KeyedSubtree(
                    key: coinKey,
                    child: SigCoinCount(
                      palette: p,
                      amount: data.coins,
                      size: 30,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            SizedBox(
              height: 76,
              child: Row(
                children: [
                  KeyedSubtree(
                    key: movesKey,
                    child: SigMovesEmblem(
                      palette: p,
                      left: data.movesLeft,
                      budget: data.moveBudget,
                      time: time,
                      charge: data.movesCharge,
                      gained: data.movesGained,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _Objective(palette: p, goals: data.goals),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({required this.palette, required this.label, this.onTap});

  final SignaturePalette palette;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    button: true,
    label: label,
    onTap: onTap,
    excludeSemantics: true,
    child: SigPressable(
      onTap: onTap,
      child: SizedBox.square(dimension: 48, child: Center(child: _face())),
    ),
  );

  Widget _face() => Container(
    width: 42,
    height: 42,
    decoration: BoxDecoration(
      color: palette.surface,
      shape: BoxShape.circle,
      border: Border.all(color: palette.surfaceEdge, width: 1.5),
      boxShadow: [BoxShadow(color: palette.shadow, offset: const Offset(0, 2))],
    ),
    child: Center(
      child: SigArt(
        size: 18,
        look: palette.text,
        draw: (c) => SigIcons.pause(c, palette.text),
      ),
    ),
  );
}

class _Level extends StatelessWidget {
  const _Level({required this.palette, required this.level});

  final SignaturePalette palette;
  final int level;

  /// Level 0 is the daily challenge (Phase 9).
  bool get _daily => level == 0;

  @override
  Widget build(BuildContext context) => Semantics(
    label: _daily ? 'Daily challenge' : 'Level $level',
    excludeSemantics: true,
    // Large text scales down to the HUD slot instead of overflowing it
    // (Phase 18F §20, text scale 1.3).
    child: FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerStart,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _daily ? 'TODAY' : 'LEVEL',
            style: SigType.label.copyWith(color: palette.textMuted, height: 1),
          ),
          Text(
            _daily ? 'DAILY' : '$level',
            style: SigType.counter.copyWith(
              color: palette.text,
              fontSize: _daily ? 22 : 28,
            ),
          ),
        ],
      ),
    ),
  );
}

/// Lives: one large enamel heart and a count. A lost life cracks the
/// heart and drains its colour; the caller drops the count once it has
/// broken.
class _Hearts extends StatelessWidget {
  const _Hearts({required this.palette, required this.data});

  final SignaturePalette palette;
  final SigHudData data;

  @override
  Widget build(BuildContext context) {
    final losing = data.heartLoss > 0 && data.heartLoss < 1;
    final shown = data.lives;
    return Semantics(
      label: '${data.lives} of ${data.maxLives} lives',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SigArt(
            size: 30,
            look: (losing, data.heartLoss, data.lives, palette),
            draw: (c) => losing
                ? SigIcons.heart(c, palette, crack: data.heartLoss)
                : SigIcons.heart(c, palette, empty: data.lives <= 0),
          ),
          const SizedBox(width: 6),
          Text(
            '$shown',
            style: SigType.counter.copyWith(color: palette.text, fontSize: 26),
          ),
        ],
      ),
    );
  }
}

class _Objective extends StatelessWidget {
  const _Objective({required this.palette, required this.goals});

  final SignaturePalette palette;
  final List<SigGoal> goals;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final done = goals.where((g) => g.powered).length;
    return Semantics(
      label: '$done of ${goals.length} devices powered',
      excludeSemantics: true,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'POWER UP  $done / ${goals.length}',
            style: SigType.label.copyWith(color: p.textMuted),
          ),
          const SizedBox(height: 4),
          // Every device and its tick stay whole at any width (Phase 18B).
          SigDeviceStrip(
            palette: p,
            goals: goals,
            preferred: 47,
            minimum: 32,
            checks: true,
            channelBadges: goals.map((e) => e.channel).toSet().length > 1,
          ),
        ],
      ),
    );
  }
}
