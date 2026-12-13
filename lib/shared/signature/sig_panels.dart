import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/shared/signature/sig_icons.dart';
import 'package:snap_circuit/shared/signature/sig_ink.dart';
import 'package:snap_circuit/shared/signature/sig_widgets.dart';

/// A centred modal panel over a dimmed screen (pause, out of lives).
class SigModal extends StatelessWidget {
  const SigModal({
    required this.palette,
    required this.behind,
    required this.title,
    required this.children,
    this.accent,
    super.key,
  });

  final SignaturePalette palette;
  final Widget behind;
  final String title;
  final List<Widget> children;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Stack(
      children: [
        Positioned.fill(child: behind),
        Positioned.fill(child: ColoredBox(color: p.scrim)),
        Center(
          child: Container(
            width: 330,
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(26),
              border: Border(
                top: BorderSide(color: accent ?? p.accent, width: 4),
              ),
              boxShadow: [BoxShadow(color: p.shadow, blurRadius: 30)],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: SigType.headline.copyWith(color: p.text, fontSize: 36),
                ),
                const SizedBox(height: 16),
                ...children,
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Pause: resume first. Restart and leaving warn about the life cost
/// when the attempt already has a move (GDD §8: abandoning after
/// meaningful play counts as a failure).
class SigPause extends StatelessWidget {
  const SigPause({
    required this.palette,
    required this.behind,
    required this.onResume,
    required this.onRestart,
    required this.onMenu,
    this.costsLife = false,
    super.key,
  });

  final SignaturePalette palette;
  final Widget behind;
  final VoidCallback onResume;
  final VoidCallback onRestart;
  final VoidCallback onMenu;

  /// Whether restarting now uses a life.
  final bool costsLife;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return SigModal(
      palette: p,
      behind: behind,
      title: 'PAUSED',
      children: [
        SigButton(
          palette: p,
          label: 'RESUME',
          onPressed: onResume,
          colour: p.success,
        ),
        const SizedBox(height: 10),
        SigButton(
          palette: p,
          label: 'RESTART',
          onPressed: onRestart,
          colour: p.warning,
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SigArt(size: 16, draw: (c) => SigIcons.heart(c, p)),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                costsLife
                    ? 'Restarting or leaving now uses 1 life'
                    : 'Restarting or leaving now is free',
                style: SigType.body.copyWith(color: p.textMuted, fontSize: 13),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SigButton.secondary(palette: p, label: 'MENU', onPressed: onMenu),
      ],
    );
  }
}

/// Out of lives (GDD §8): the real next-heart countdown. PLAY appears as
/// soon as a life is back; menus stay usable and nothing is forced.
/// Buying a refill arrives with the economy features (Phase 7).
class SigOutOfLives extends StatelessWidget {
  const SigOutOfLives({
    required this.palette,
    required this.behind,
    required this.lives,
    required this.maxLives,
    required this.millisUntilNext,
    required this.regen,
    required this.onMenu,
    this.onPlay,
    this.onWatchAd,
    super.key,
  });

  final SignaturePalette palette;
  final Widget behind;
  final int lives;
  final int maxLives;

  /// Time to the next life, or null when lives are full.
  final int? millisUntilNext;

  /// Time for one life to regenerate.
  final Duration regen;
  final VoidCallback onMenu;
  final VoidCallback? onPlay;

  /// A voluntary rewarded ad for one life; hidden when null.
  final VoidCallback? onWatchAd;

  static String countdown(int? millis) {
    if (millis == null) return '--:--';
    final total = (millis / 1000).ceil();
    final m = total ~/ 60;
    final s = total % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return SigModal(
      palette: p,
      behind: behind,
      title: lives > 0 ? 'LIFE RESTORED' : 'OUT OF LIVES',
      accent: p.heart,
      children: [
        Semantics(
          label: '$lives of $maxLives lives',
          excludeSemantics: true,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < maxLives; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: SigArt(
                    size: 34,
                    draw: (c) => SigIcons.heart(c, p, empty: i >= lives),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Text('NEXT LIFE IN', style: SigType.label.copyWith(color: p.textMuted)),
        Semantics(
          liveRegion: true,
          child: Text(
            countdown(millisUntilNext),
            style: SigType.levelNumber.copyWith(color: p.text, fontSize: 52),
          ),
        ),
        const SizedBox(height: 14),
        if (onPlay case final play?) ...[
          SigButton(
            palette: p,
            label: 'PLAY',
            onPressed: play,
            colour: p.success,
          ),
          const SizedBox(height: 10),
        ],
        if (onWatchAd case final watch?) ...[
          SigButton(
            palette: p,
            label: 'WATCH AD · +1 LIFE',
            onPressed: watch,
            colour: p.accent,
          ),
          const SizedBox(height: 10),
        ],
        SigButton.secondary(palette: p, label: 'MENU', onPressed: onMenu),
        const SizedBox(height: 10),
        Text(
          'One life every ${regen.inMinutes} minutes, even while the game '
          'is closed.',
          textAlign: TextAlign.center,
          style: SigType.body.copyWith(color: p.textMuted, fontSize: 13),
        ),
      ],
    );
  }
}
