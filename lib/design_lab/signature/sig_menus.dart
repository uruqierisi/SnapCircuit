import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/core/constants/app_constants.dart';
import 'package:snap_circuit/design_lab/board/lab_scene.dart';
import 'package:snap_circuit/design_lab/signature/sig_board_game.dart';
import 'package:snap_circuit/design_lab/signature/sig_icons.dart';
import 'package:snap_circuit/design_lab/signature/sig_ink.dart';
import 'package:snap_circuit/design_lab/signature/sig_layers.dart';
import 'package:snap_circuit/design_lab/signature/sig_menu_parts.dart';
import 'package:snap_circuit/design_lab/signature/sig_progress_preview.dart';
import 'package:snap_circuit/design_lab/signature/sig_widgets.dart';

/// The official logo, unmodified (byte-identical copies of the approved
/// PNGs, D-053). Light: primary stacked logo (01, transparent). Dark: the
/// dark-background logo (05), whose opaque ground is Midnight Navy, the
/// same colour as the Concept D dark foundation. Only empty margin is
/// cropped; the artwork is never redrawn or recoloured.
class SigLogo extends StatelessWidget {
  const SigLogo({required this.palette, this.width = 260, super.key});

  final SignaturePalette palette;
  final double width;

  static const String light = 'assets/design_lab/branding/01-primary-logo.png';
  static const String dark =
      'assets/design_lab/branding/05-dark-background-logo.png';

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

/// Main menu: logo, a live powered circuit as the hero (real engine and
/// the real board renderer), a big Play action, secondary destinations,
/// and the attribution footer.
class SigMainMenu extends StatefulWidget {
  const SigMainMenu({
    required this.palette,
    required this.hero,
    this.level = SigProgressPreview.current,
    super.key,
  });

  final SignaturePalette palette;

  /// A solved campaign board shown as the hero.
  final LabScene hero;
  final int level;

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
  Widget build(BuildContext context) {
    final p = widget.palette;
    return Stack(
      children: [
        Positioned.fill(child: SigBackdrop(palette: p)),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              children: [
                const SizedBox(height: 8),
                _TopBar(palette: p),
                SigLogo(palette: p, width: 250),
                Expanded(child: GameWidget(game: _game)),
                const SizedBox(height: 10),
                SigMenuProgress(palette: p),
                const SizedBox(height: 12),
                SigButton(
                  palette: p,
                  label: 'PLAY  ·  LEVEL ${widget.level}',
                  onPressed: () {},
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
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: SigDestination(
                        palette: p,
                        label: 'DEVICES',
                        icon: SigDestination.devicesIcon(p),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: SigDestination(
                        palette: p,
                        label: 'DAILY',
                        icon: SigDestination.dailyIcon(p),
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
  const _TopBar({required this.palette});

  final SignaturePalette palette;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Row(
      children: [
        SigArt(size: 24, draw: (c) => SigIcons.heart(c, p)),
        const SizedBox(width: 6),
        Text('5', style: SigType.counter.copyWith(color: p.text, fontSize: 22)),
        const SizedBox(width: 16),
        SigCoinCount(palette: p, amount: 240, size: 24),
        const Spacer(),
        Semantics(
          button: true,
          label: 'Settings',
          child: SigArt(size: 30, draw: (c) => SigIcons.gear(c, p, p.text)),
        ),
      ],
    );
  }
}
