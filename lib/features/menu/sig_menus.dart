import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/core/constants/app_constants.dart';
import 'package:snap_circuit/features/menu/sig_menu_parts.dart';
import 'package:snap_circuit/game/board/board_scene.dart';
import 'package:snap_circuit/game/board/sig_board_game.dart';
import 'package:snap_circuit/game/progression/progress_view.dart';
import 'package:snap_circuit/shared/signature/sig_icons.dart';
import 'package:snap_circuit/shared/signature/sig_ink.dart';
import 'package:snap_circuit/shared/signature/sig_layers.dart';
import 'package:snap_circuit/shared/signature/sig_pressable.dart';
import 'package:snap_circuit/shared/signature/sig_widgets.dart';

/// The official logo, unmodified (byte-identical copies of the approved
/// PNGs, D-053, D-055). Light: primary stacked logo (01, transparent). Dark: the
/// dark-background logo (05), whose opaque ground is Midnight Navy, the
/// same colour as the Concept D dark foundation. Only empty margin is
/// cropped; the artwork is never redrawn or recoloured.
class SigLogo extends StatelessWidget {
  const SigLogo({required this.palette, this.width = 260, super.key});

  final SignaturePalette palette;
  final double width;

  static const String light = 'assets/branding/logo/01-primary-logo.png';
  static const String dark = 'assets/branding/logo/05-dark-background-logo.png';

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'SNAP CIRCUIT',
    image: true,
    child: SizedBox(
      width: width,
      height: width * 0.7,
      child: ClipRect(
        child: Image.asset(
          palette.dark ? dark : light,
          fit: BoxFit.cover,
          filterQuality: FilterQuality.medium,
        ),
      ),
    ),
  );
}

/// Mandatory attribution, exact text (`AppConstants.attribution`).
class SigAttribution extends StatelessWidget {
  const SigAttribution({required this.palette, super.key});

  final SignaturePalette palette;

  @override
  Widget build(BuildContext context) => Text(
    AppConstants.attribution,
    style: SigType.body.copyWith(color: palette.textMuted, fontSize: 12),
  );
}

/// Splash: logo on the brand foundation, a charging bar, attribution.
class SigSplash extends StatelessWidget {
  const SigSplash({required this.palette, super.key});

  final SignaturePalette palette;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return ColoredBox(
      color: p.backgroundTop,
      child: SafeArea(
        child: SigClock(
          builder: (context, t) => Column(
            children: [
              const Spacer(flex: 3),
              SigLogo(palette: p, width: 300),
              const SizedBox(height: 28),
              _ChargeBar(palette: p, k: (t / 1.6).clamp(0.0, 1.0)),
              const Spacer(flex: 4),
              SigAttribution(palette: p),
              const SizedBox(height: 18),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChargeBar extends StatelessWidget {
  const _ChargeBar({required this.palette, required this.k});

  final SignaturePalette palette;
  final double k;

  @override
  Widget build(BuildContext context) => Container(
    width: 180,
    height: 10,
    decoration: BoxDecoration(
      color: palette.dark ? palette.surface : palette.surfaceEdge,
      borderRadius: BorderRadius.circular(5),
    ),
    alignment: Alignment.centerLeft,
    child: FractionallySizedBox(
      widthFactor: 0.08 + 0.92 * k,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(5),
          gradient: LinearGradient(
            colors: [palette.accent, palette.energyOf(0)],
          ),
        ),
      ),
    ),
  );
}

/// Everything the main menu shows, from real player state.
/// [level] is what PLAY opens: a saved attempt, else the current level.
typedef SigMenuData = ({
  ProgressView progress,
  int lives,
  int coins,
  int level,
});

/// Main menu: logo, a live powered circuit as the hero (real engine and
/// the real board renderer), a big Play action for the next level, the
/// map and collection, and the attribution footer.
class SigMainMenu extends StatefulWidget {
  const SigMainMenu({
    required this.palette,
    required this.hero,
    required this.data,
    required this.onPlay,
    required this.onMap,
    required this.onDevices,
    required this.onSettings,
    super.key,
  });

  final SignaturePalette palette;

  /// A solved board shown as the hero (never the level about to be played).
  final BoardScene hero;
  final SigMenuData data;
  final VoidCallback? onPlay;
  final VoidCallback onMap;
  final VoidCallback onDevices;
  final VoidCallback onSettings;

  @override
  State<SigMainMenu> createState() => _SigMainMenuState();
}

class _SigMainMenuState extends State<SigMainMenu> {
  late final SigBoardGame _game = SigBoardGame(
    scene: widget.hero,
    palette: widget.palette,
    pixelRatio:
        WidgetsBinding.instance.platformDispatcher.views.first.devicePixelRatio,
  );

  @override
  void didUpdateWidget(SigMainMenu old) {
    super.didUpdateWidget(old);
    if (old.palette != widget.palette) _game.palette = widget.palette;
    if (old.hero != widget.hero) _game.show(widget.hero);
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final d = widget.data;
    return Stack(
      children: [
        Positioned.fill(child: SigBackdrop(palette: p)),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              children: [
                const SizedBox(height: 8),
                _TopBar(
                  palette: p,
                  lives: d.lives,
                  coins: d.coins,
                  onSettings: widget.onSettings,
                ),
                SigLogo(palette: p, width: 250),
                Expanded(
                  child: ExcludeSemantics(child: GameWidget(game: _game)),
                ),
                const SizedBox(height: 10),
                SigMenuProgress(palette: p, progress: d.progress),
                const SizedBox(height: 12),
                SigButton(
                  palette: p,
                  label: 'PLAY  ·  LEVEL ${d.level}',
                  onPressed: widget.onPlay,
                  height: 66,
                  colour: p.success,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: SigDestination(
                        palette: p,
                        label: 'MAP',
                        icon: SigDestination.mapIcon(p),
                        onTap: widget.onMap,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: SigDestination(
                        palette: p,
                        label: 'DEVICES',
                        icon: SigDestination.devicesIcon(p),
                        onTap: widget.onDevices,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                SigAttribution(palette: p),
                const SizedBox(height: 10),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.palette,
    required this.lives,
    required this.coins,
    required this.onSettings,
  });

  final SignaturePalette palette;
  final int lives;
  final int coins;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Row(
      children: [
        Semantics(
          label: '$lives lives',
          excludeSemantics: true,
          child: Row(
            children: [
              SigArt(size: 24, draw: (c) => SigIcons.heart(c, p)),
              const SizedBox(width: 6),
              Text(
                '$lives',
                style: SigType.counter.copyWith(color: p.text, fontSize: 22),
              ),
            ],
          ),
        ),
        const SizedBox(width: 16),
        Semantics(
          label: '$coins coins',
          excludeSemantics: true,
          child: SigCoinCount(palette: p, amount: coins, size: 24),
        ),
        const Spacer(),
        Semantics(
          container: true,
          button: true,
          label: 'Settings',
          onTap: onSettings,
          excludeSemantics: true,
          child: SigPressable(
            onTap: onSettings,
            child: SizedBox.square(
              dimension: 48,
              child: Center(
                child: SigArt(
                  size: 30,
                  draw: (c) => SigIcons.gear(c, p, p.text),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
