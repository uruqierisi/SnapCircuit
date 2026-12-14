import 'package:flutter/material.dart';
import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/game/board/sig_device_art.dart';
import 'package:snap_circuit/shared/signature/sig_hud.dart';
import 'package:snap_circuit/shared/signature/sig_icons.dart';
import 'package:snap_circuit/shared/signature/sig_ink.dart';
import 'package:snap_circuit/shared/signature/sig_mascot.dart';
import 'package:snap_circuit/shared/signature/sig_widgets.dart';

/// One way to continue the same attempt from Out of Moves (GDD §8):
/// undo, a booster, or more moves. [onPressed] null = shown, unavailable.
typedef SigRecovery = ({String label, VoidCallback? onPressed});

/// Out of Moves: what is still unpowered, the exact life cost of retrying
/// (GDD §8: a life is deducted only when the failed attempt is finalised,
/// and Retry finalises it), and a prominent Retry. It rises from the
/// bottom, so the HUD stays fully visible.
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
    this.still = false,
    super.key,
  });

  /// Reduced motion: Ohmi holds still.
  final bool still;

  /// Height of the worried Ohmi peeking over the panel's top-right edge.
  static const double mascotHeight = 104;

  final SignaturePalette palette;
  final double t;
  final List<SigGoal> goals;
  final int lives;
  final int maxLives;
  final double time;
  final VoidCallback? onRetry;

  /// Ways to continue; when present they replace the device row.
  final List<SigRecovery> recovery;

  static const double panelHeight = 262;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final rise = SigMotion.outCurve.transform(t.clamp(0.0, 1.0));
    final done = goals.where((g) => g.powered).length;
    final after = lives - 1;
    final inset = MediaQuery.paddingOf(context).bottom;
    return Transform.translate(
      offset: Offset(0, (1 - rise) * (panelHeight + 40 + inset)),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            right: 6,
            top: -mascotHeight * 0.66,
            child: ExcludeSemantics(
              child: SigMascot(
                height: mascotHeight,
                pose: MascotPose.worried,
                still: still,
              ),
            ),
          ),
          _panel(context, p, done, after, inset),
        ],
      ),
    );
  }

  Widget _panel(
    BuildContext context,
    SignaturePalette p,
    int done,
    int after,
    double inset,
  ) {
    return Container(
      height: panelHeight + inset,
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(top: BorderSide(color: p.danger, width: 3)),
        boxShadow: [
          BoxShadow(
            color: p.shadow,
            blurRadius: 24,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      padding: EdgeInsets.fromLTRB(20, 18, 20, 16 + inset),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SigArt(
                size: 30,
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
                    style: SigType.headline.copyWith(
                      color: p.text,
                      fontSize: 34,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            '$done of ${goals.length} devices powered',
            style: SigType.body.copyWith(color: p.textMuted),
          ),
          const SizedBox(height: 6),
          if (recovery.isNotEmpty)
            SizedBox(
              height: 52,
              child: Row(
                children: [
                  for (final (i, r) in recovery.indexed) ...[
                    if (i > 0) const SizedBox(width: 8),
                    Expanded(
                      child: SigButton(
                        palette: p,
                        label: r.label,
                        height: 44,
                        onPressed: r.onPressed,
                        colour: p.success,
                      ),
                    ),
                  ],
                ],
              ),
            )
          else
            SizedBox(
              height: 52,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final g in goals.take(8))
                      Opacity(
                        opacity: g.powered ? 1 : 0.75,
                        child: SigDeviceView(
                          palette: p,
                          size: 38,
                          state: SigDeviceState(
                            device: g.device,
                            channel: g.channel,
                            lit: g.powered ? 1 : 0,
                            time: time,
                            badge: false,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          const Spacer(),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SigArt(size: 18, draw: (c) => SigIcons.heart(c, p)),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  after >= 0
                      ? 'Retry uses 1 life  ·  $after of $maxLives left'
                      : 'No lives left',
                  style: SigType.body.copyWith(
                    color: p.text,
                    fontWeight: FontWeight.w700,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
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
