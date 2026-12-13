import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/game/board/sig_device_art.dart';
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
  });

  final int level;
  final int lives;
  final int maxLives;
  final int coins;
  final int movesLeft;
  final int moveBudget;
  final List<SigGoal> goals;

  /// 0…1 progress of the heart being lost (the heart at index [lives]).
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
    this.onPause,
    super.key,
  });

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
                  SigMovesEmblem(
                    palette: p,
                    left: data.movesLeft,
                    budget: data.moveBudget,
                    time: time,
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
      child: SigArt(size: 18, draw: (c) => SigIcons.pause(c, palette.text)),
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
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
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
  );
}

/// Lives: one large enamel heart and a count. A lost life cracks the
/// heart and drains its colour before the count drops.
class _Hearts extends StatelessWidget {
  const _Hearts({required this.palette, required this.data});

  final SignaturePalette palette;
  final SigHudData data;

  @override
  Widget build(BuildContext context) {
    final losing = data.heartLoss > 0 && data.heartLoss < 1;
    final shown = losing ? data.lives + 1 : data.lives;
    return Semantics(
      label: '${data.lives} of ${data.maxLives} lives',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SigArt(
            size: 30,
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
    final size = switch (goals.length) {
      > 5 => 26.0,
      > 4 => 30.0,
      _ => 36.0,
    };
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
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final g in goals)
                  Padding(
                    padding: const EdgeInsets.only(right: 2),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        SigDeviceView(
                          palette: p,
                          size: size,
                          state: SigDeviceState(
                            device: g.device,
                            channel: g.channel,
                            lit: g.powered ? 1 : 0,
                            badge:
                                goals.map((e) => e.channel).toSet().length > 1,
                          ),
                        ),
                        if (g.powered)
                          Positioned(
                            right: 0,
                            top: 0,
                            child: _Check(palette: p),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Check extends StatelessWidget {
  const _Check({required this.palette});

  final SignaturePalette palette;

  @override
  Widget build(BuildContext context) => Container(
    width: 16,
    height: 16,
    decoration: BoxDecoration(
      color: palette.success,
      shape: BoxShape.circle,
      border: Border.all(color: palette.surface, width: 2),
    ),
    child: CustomPaint(painter: _Tick(palette.onAccent)),
  );
}

class _Tick extends CustomPainter {
  _Tick(this.colour);

  final Color colour;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.24, w * 0.52)
        ..lineTo(w * 0.43, w * 0.7)
        ..lineTo(w * 0.76, w * 0.32),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.16
        ..strokeCap = StrokeCap.round
        ..color = colour,
    );
  }

  @override
  bool shouldRepaint(_Tick old) => old.colour != colour;
}
