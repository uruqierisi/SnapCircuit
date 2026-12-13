import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/core/constants/app_constants.dart';
import 'package:snap_circuit/design_lab/signature/sig_icons.dart';
import 'package:snap_circuit/design_lab/signature/sig_ink.dart';
import 'package:snap_circuit/design_lab/signature/sig_layers.dart';
import 'package:snap_circuit/design_lab/signature/sig_widgets.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';

/// Settings preview (non-functional switches, design only).
class SigSettings extends StatelessWidget {
  const SigSettings({required this.palette, super.key});

  final SignaturePalette palette;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Stack(
      children: [
        Positioned.fill(child: SigBackdrop(palette: p)),
        SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              Text('SETTINGS', style: SigType.headline.copyWith(color: p.text)),
              const SizedBox(height: 16),
              _Group(
                palette: p,
                children: [
                  _Toggle(palette: p, label: 'Music', on: true),
                  _Toggle(palette: p, label: 'Sound effects', on: true),
                  _Toggle(palette: p, label: 'Haptics', on: true),
                  _Toggle(palette: p, label: 'Reduce motion', on: false),
                ],
              ),
              const SizedBox(height: 14),
              _Group(
                palette: p,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: [
                        Text('Theme', style: _rowStyle(p)),
                        const Spacer(),
                        _Segments(palette: p),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _Group(
                palette: p,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('About', style: _rowStyle(p)),
                        const SizedBox(height: 6),
                        Text(
                          AppConstants.attribution,
                          style: SigType.body.copyWith(
                            color: p.accent,
                            fontWeight: FontWeight.w700,
                            decoration: TextDecoration.underline,
                            decorationColor: p.accent,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          AppConstants.developerUrl,
                          style: SigType.body.copyWith(
                            color: p.textMuted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  static TextStyle _rowStyle(SignaturePalette p) => SigType.body.copyWith(
    color: p.text,
    fontWeight: FontWeight.w700,
    fontSize: 16,
  );
}

class _Group extends StatelessWidget {
  const _Group({required this.palette, required this.children});

  final SignaturePalette palette;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
    decoration: BoxDecoration(
      color: palette.surface,
      borderRadius: BorderRadius.circular(SigRadii.panel),
      border: Border.all(color: palette.surfaceEdge),
    ),
    child: Column(children: children),
  );
}

class _Toggle extends StatelessWidget {
  const _Toggle({required this.palette, required this.label, required this.on});

  final SignaturePalette palette;
  final String label;
  final bool on;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Semantics(
      toggled: on,
      label: label,
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Text(label, style: SigSettings._rowStyle(p)),
            const Spacer(),
            Container(
              width: 56,
              height: 32,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: on ? p.success : p.lockedBody,
                borderRadius: BorderRadius.circular(16),
              ),
              alignment: on ? Alignment.centerRight : Alignment.centerLeft,
              child: Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: p.core,
                  shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: p.shadow, blurRadius: 3)],
                ),
                child: on
                    ? SigArt(
                        size: 14,
                        draw: (c) => c.drawPath(
                          SigIcons.bolt(0.9),
                          Paint()..color = p.success,
                        ),
                      )
                    : null,
              ),
            ),
            const SizedBox(width: 4),
            Text(
              on ? 'ON' : 'OFF',
              style: SigType.label.copyWith(color: p.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}

class _Segments extends StatelessWidget {
  const _Segments({required this.palette});

  final SignaturePalette palette;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final selected = p.dark ? 'DARK' : 'LIGHT';
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: p.surfaceHigh,
        borderRadius: BorderRadius.circular(SigRadii.chip + 3),
        border: Border.all(color: p.surfaceEdge),
      ),
      child: Row(
        children: [
          for (final s in const ['LIGHT', 'DARK', 'SYSTEM'])
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: s == selected ? p.accent : null,
                borderRadius: BorderRadius.circular(SigRadii.chip),
              ),
              child: Text(
                s,
                style: SigType.label.copyWith(
                  color: s == selected ? p.onAccent : p.textMuted,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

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

/// Pause: resume first; restarting after play warns about the life cost
/// (GDD §8: abandoning after meaningful play counts as a failure).
class SigPause extends StatelessWidget {
  const SigPause({required this.palette, required this.behind, super.key});

  final SignaturePalette palette;
  final Widget behind;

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
          onPressed: () {},
          colour: p.success,
        ),
        const SizedBox(height: 10),
        SigButton(
          palette: p,
          label: 'RESTART',
          onPressed: () {},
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
                'Restarting now uses 1 life',
                style: SigType.body.copyWith(color: p.textMuted, fontSize: 13),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: SigButton(
                palette: p,
                label: 'MAP',
                onPressed: () {},
                colour: p.materials[0],
                height: 50,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: SigButton(
                palette: p,
                label: 'SETTINGS',
                onPressed: () {},
                colour: p.lockedBody,
                height: 50,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Out of lives (GDD §8): the next-heart countdown and the coin refill.
/// Menus stay usable; nothing is forced. The countdown is a static
/// preview value.
class SigOutOfLives extends StatelessWidget {
  const SigOutOfLives({required this.palette, required this.behind, super.key});

  final SignaturePalette palette;
  final Widget behind;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return SigModal(
      palette: p,
      behind: behind,
      title: 'OUT OF LIVES',
      accent: p.heart,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < 5; i++)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: SigArt(
                  size: 34,
                  draw: (c) => SigIcons.heart(c, p, empty: true),
                ),
              ),
          ],
        ),
        const SizedBox(height: 14),
        Text('NEXT LIFE IN', style: SigType.label.copyWith(color: p.textMuted)),
        Text(
          '24:13',
          style: SigType.levelNumber.copyWith(color: p.text, fontSize: 52),
        ),
        const SizedBox(height: 14),
        SigButton(
          palette: p,
          label: 'REFILL  ·  ${EconomyConfig.standard.refillLivesCost}',
          onPressed: () {},
          colour: p.heart,
          icon: SigArt(size: 24, draw: (c) => SigIcons.coin(c, p)),
        ),
        const SizedBox(height: 10),
        Text(
          'Map, devices and settings stay open.',
          textAlign: TextAlign.center,
          style: SigType.body.copyWith(color: p.textMuted, fontSize: 13),
        ),
      ],
    );
  }
}
