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
import 'package:snap_circuit/shared/signature/sig_mascot_emote.dart';
import 'package:snap_circuit/shared/signature/sig_recovery_tile.dart';
import 'package:snap_circuit/shared/signature/sig_widgets.dart';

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
    this.retryCostsLife = true,
    super.key,
  });

  /// False in the daily challenge, whose retry is free: the line under
  /// the hearts says so instead of quoting a life cost.
  final bool retryCostsLife;

  /// Reduced motion: Ohmi holds still.
  final bool still;

  /// Height of the worried Ohmi in the panel's header (Phase 18C Part 2:
  /// inside the panel, never over the board).
  static const double mascotHeight = 72;

  /// Height the board must clear: Ohmi sits inside the panel, so only the
  /// panel itself (L140: no tile is ever covered).
  static const double liftHeight = panelHeight;

  final SignaturePalette palette;
  final double t;
  final List<SigGoal> goals;

  /// Lives before Retry is paid. Held steady through [heartLoss] by the
  /// caller (`RetryLifeDisplay`), so the text never changes mid-retry.
  final int lives;
  final int maxLives;
  final double time;
  final VoidCallback? onRetry;

  /// Ways to continue the same attempt, with their costs in the label.
  final List<SigRecovery> recovery;

  /// 0…1 crack of the life Retry spent; 0 until it is deducted.
  final double heartLoss;

  static const double panelHeight = 360;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final rise = SigMotion.outCurve.transform(t.clamp(0.0, 1.0));
    final inset = MediaQuery.paddingOf(context).bottom;
    return Transform.translate(
      offset: Offset(0, (1 - rise) * (panelHeight + 40 + inset)),
      // The panel has a fixed height the board lift relies on; large
      // text is capped so the recovery tiles and RETRY always fit (Phase
      // 18F.1 §17: 1.3 overflowed on high levels).
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: maxTextScale,
        child: _panel(p, inset),
      ),
    );
  }

  /// The largest text scale the Out of Moves panel uses.
  static const double maxTextScale = 1.15;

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
          SizedBox(
            height: mascotHeight,
            child: Row(
              children: [
                _Ohmi(palette: p, heartLoss: heartLoss, still: still),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _Title(palette: p),
                      // Every level has devices; only a bare fixture has
                      // none.
                      if (goals.isNotEmpty)
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            left == 1 && goals.length > 1
                                ? '$done of ${goals.length} devices powered'
                                      ' · one to go'
                                : '$done of ${goals.length} devices powered',
                            maxLines: 1,
                            style: SigType.body.copyWith(color: p.textMuted),
                          ),
                        ),
                    ],
                  ),
                ),
                // Balances Ohmi so the title reads centred on wide panels.
                const SizedBox(width: 12),
              ],
            ),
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
            const SizedBox(height: 2),
            Text(
              'KEEP THIS ATTEMPT',
              style: SigType.label.copyWith(
                color: p.textMuted,
                fontSize: 11,
                letterSpacing: 1.5,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                for (final (i, r) in recovery.indexed) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(
                    child: SigRecoveryTile(palette: p, option: r),
                  ),
                ],
              ],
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
              still: still,
            ),
          ),
          const SizedBox(height: 4),
          // One line, shrunk a little on a narrow phone rather than wrapped
          // over RETRY (Phase 18F.1 §17).
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              switch (lives) {
                _ when !retryCostsLife =>
                  'Retry is free in the daily challenge',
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
              maxLines: 1,
              style: SigType.body.copyWith(
                color: p.text,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 10),
          SigButton(
            palette: p,
            label: 'RETRY',
            onPressed: lives > 0 || !retryCostsLife ? onRetry : null,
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
      children: [
        SigArt(
          size: 24,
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
        const SizedBox(width: 8),
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              'OUT OF MOVES',
              maxLines: 1,
              style: SigType.headline.copyWith(color: p.text, fontSize: 30),
            ),
          ),
        ),
      ],
    );
  }
}

/// Ohmi in the header niche: thinking it over, sad and sinking a little
/// once Retry has spent a life (the heart cracks below at the same time).
class _Ohmi extends StatelessWidget {
  const _Ohmi({
    required this.palette,
    required this.heartLoss,
    required this.still,
  });

  final SignaturePalette palette;
  final double heartLoss;
  final bool still;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    const h = SigFailure.mascotHeight;
    final sink = still ? 0.0 : heartLoss * 3;
    return SizedBox.square(
      dimension: h,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              Color.lerp(p.surfaceHigh, p.danger, 0.12 + 0.12 * heartLoss) ??
                  p.surfaceHigh,
              p.surface.withValues(alpha: 0),
            ],
          ),
        ),
        child: ExcludeSemantics(
          child: Transform.translate(
            offset: Offset(0, sink),
            // Ohmi hovers ±1.2 % of its height; 0.88 keeps the hover and
            // antenna inside the header.
            child: Center(
              child: SigMascot(
                height: h * 0.88,
                pose: MascotPose.worried,
                // Phase 18D: a wink while the player can still recover; sad
                // only as a heart is actually spent.
                emote: heartLoss > 0
                    ? MascotEmote.sad
                    : MascotEmote.encouraging,
                still: still,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
