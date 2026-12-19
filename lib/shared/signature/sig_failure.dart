import 'package:flutter/material.dart';
import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/shared/signature/sig_device_strip.dart';
import 'package:snap_circuit/shared/signature/sig_hud.dart';
import 'package:snap_circuit/shared/signature/sig_icons.dart';
import 'package:snap_circuit/shared/signature/sig_ink.dart';
import 'package:snap_circuit/shared/signature/sig_life_row.dart';
import 'package:snap_circuit/shared/signature/sig_mascot.dart';
import 'package:snap_circuit/shared/signature/sig_widgets.dart';

/// One way to continue the same attempt from Out of Moves (GDD §8):
/// undo, a booster, or more moves. [onPressed] null = shown, unavailable.
typedef SigRecovery = ({String label, VoidCallback? onPressed});

/// Out of Moves (Phase 18.11): what is still unpowered, the ways to
/// continue this attempt with their real costs, the player's hearts and
/// the exact life cost of retrying (GDD §8: a life is deducted only when
/// the failed attempt is finalised, and Retry finalises it), then a
/// prominent Retry. Recovery options are secondary to Retry. It rises
/// from the bottom, so the HUD stays fully visible. During [heartLoss]
/// (after the life is saved) the spent heart cracks in the panel too.
class SigFailure extends StatelessWidget {
  const SigFailure({
    required this.palette,
    required this.t,
    required this.goals,
    required this.lives,
    required this.time,
    this.maxLives = 5,
    this.onRetry,
    this.recovery = const [],
    this.heartLoss = 0,
    this.still = false,
    super.key,
  });

  /// Reduced motion: Ohmi holds still.
  final bool still;

  /// Height of the worried Ohmi peeking over the panel's top-right edge.
  static const double mascotHeight = 104;

  /// How far Ohmi's animation envelope (antenna and hover included)
  /// rises over the panel. The result lift keeps the board above it, so
  /// the worried Ohmi never covers a tile the player must inspect before
  /// choosing Undo, Free Turn or more moves (Phase 18B, L140).
  static const double mascotPeek = 40;

  /// Height the board must clear: the panel plus Ohmi's peek.
  static const double liftHeight = panelHeight + mascotPeek;

  final SignaturePalette palette;
  final double t;
  final List<SigGoal> goals;

  /// Lives before Retry is paid (during [heartLoss], before the deduction).
  final int lives;
  final int maxLives;
  final double time;
  final VoidCallback? onRetry;

  /// Ways to continue the same attempt, with their costs in the label.
  final List<SigRecovery> recovery;

  /// 0…1 crack of the life Retry spent; 0 until it is deducted.
  final double heartLoss;

  static const double panelHeight = 330;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final rise = SigMotion.outCurve.transform(t.clamp(0.0, 1.0));
    final inset = MediaQuery.paddingOf(context).bottom;
    // Ohmi sinks a little as the heart breaks.
    final sink = still ? 0.0 : heartLoss * 10;
    return Transform.translate(
      offset: Offset(0, (1 - rise) * (panelHeight + 40 + inset)),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            right: 6,
            // Hover travels ±1.2 % of the height; start that far lower.
            top: -mascotPeek + mascotHeight * 0.012 + sink,
            child: ExcludeSemantics(
              child: SigMascot(
                height: mascotHeight,
                pose: MascotPose.worried,
                still: still,
              ),
            ),
          ),
          _panel(p, inset),
        ],
      ),
    );
  }

  Widget _panel(SignaturePalette p, double inset) {
    final done = goals.where((g) => g.powered).length;
    final left = goals.length - done;
    return Container(
      height: panelHeight + inset,
      decoration: BoxDecoration(
        color: Color.lerp(p.surface, p.danger, p.dark ? 0.06 : 0.03),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(top: BorderSide(color: p.danger, width: 3)),
        boxShadow: [
          BoxShadow(
            color: p.shadow,
            blurRadius: 24,
            offset: const Offset(0, -6),
          ),
          BoxShadow(
            color: p.danger.withValues(alpha: 0.2),
            blurRadius: 16,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      padding: EdgeInsets.fromLTRB(20, 16, 20, 16 + inset),
      child: Column(
        children: [
          _Title(palette: p),
          const SizedBox(height: 4),
          // Every level has devices; only a bare fixture has none.
          if (goals.isNotEmpty)
            Text(
              left == 1 && goals.length > 1
                  ? '$done of ${goals.length} devices powered · one to go'
                  : '$done of ${goals.length} devices powered',
              style: SigType.body.copyWith(color: p.textMuted),
            ),
          const SizedBox(height: 4),
          SizedBox(
            height: 46,
            child: Center(
              child: SigDeviceStrip(
                palette: p,
                goals: goals,
                preferred: 46,
                minimum: 32,
                time: time,
                dimOff: true,
                alignment: MainAxisAlignment.center,
              ),
            ),
          ),
          if (recovery.isNotEmpty) ...[
            const SizedBox(height: 4),
            SizedBox(
              height: 44,
              child: Row(
                children: [
                  for (final (i, r) in recovery.indexed) ...[
                    if (i > 0) const SizedBox(width: 6),
                    Expanded(
                      child: SigButton.secondary(
                        palette: p,
                        label: r.label,
                        height: 42,
                        onPressed: r.onPressed,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
          const Spacer(),
          // The hearts show the count; the line below says it in words.
          ExcludeSemantics(
            child: SigLifeRow(
              palette: p,
              lives: lives,
              maxLives: maxLives,
              crack: heartLoss,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            switch (lives) {
              // A level needs a life to start (GDD §8): the last one buys
              // the wait for a refill, not a new attempt (emulator QA).
              1 => 'Retry uses your last life  ·  then wait for a refill',
              // The hearts show the lives now; this is after the retry.
              > 1 =>
                'Retry uses 1 life  ·  ${lives - 1} of $maxLives left '
                    'afterwards',
              _ => 'No lives left',
            },
            textAlign: TextAlign.center,
            style: SigType.body.copyWith(
              color: p.text,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          SigButton(
            palette: p,
            label: 'RETRY',
            onPressed: lives > 0 ? onRetry : null,
            colour: p.accent,
          ),
        ],
      ),
    );
  }
}

/// The power-off mark and OUT OF MOVES.
class _Title extends StatelessWidget {
  const _Title({required this.palette});

  final SignaturePalette palette;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SigArt(
          size: 28,
          draw: (c) {
            c.drawCircle(Offset.zero, 1, Paint()..color = p.danger);
            c.drawPath(SigIcons.bolt(0.62), Paint()..color = p.onAccent);
            c.drawLine(
              const Offset(-0.62, -0.62),
              const Offset(0.62, 0.62),
              SigInk(c, p).line(p.onAccent, 0.16),
            );
          },
        ),
        const SizedBox(width: 10),
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              'OUT OF MOVES',
              maxLines: 1,
              style: SigType.headline.copyWith(color: p.text, fontSize: 32),
            ),
          ),
        ),
      ],
    );
  }
}
