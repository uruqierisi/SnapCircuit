import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/app/theme/cosmetic_looks.dart';
import 'package:snap_circuit/game/board/sig_device_art.dart';
import 'package:snap_circuit/shared/signature/sig_frame_ring.dart';
import 'package:snap_circuit/shared/signature/sig_icons.dart';
import 'package:snap_circuit/shared/signature/sig_ink.dart';
import 'package:snap_circuit/shared/signature/sig_panels.dart';
import 'package:snap_circuit/shared/signature/sig_pressable.dart';
import 'package:snap_circuit/shared/signature/sig_widgets.dart';

/// The Home hub's top bar: the profile badge, lives with the next life's
/// countdown, coins and Settings, each on a glass surface that reads over
/// the lab artwork.
class SigHubTopBar extends StatelessWidget {
  const SigHubTopBar({
    required this.palette,
    required this.lives,
    required this.millisUntilNext,
    required this.coins,
    required this.onSettings,
    this.onProfile,
    this.badge,
    this.frame,
    super.key,
  });

  final SignaturePalette palette;
  final int lives;
  final int? millisUntilNext;
  final int coins;
  final VoidCallback onSettings;
  final VoidCallback? onProfile;
  final DeviceModel? badge;

  /// The equipped profile frame (Phase 17.9) around the badge.
  final FrameLook? frame;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final next = millisUntilNext;
    final timer = next == null ? 'FULL' : SigOutOfLives.countdown(next);
    return Row(
      children: [
        if (onProfile case final open?) ...[
          Semantics(
            container: true,
            button: true,
            label: 'Profile',
            onTap: open,
            excludeSemantics: true,
            child: SigPressable(
              onTap: open,
              child: _Disc(
                palette: p,
                accent: true,
                frame: frame,
                child: SigDeviceView(
                  palette: p,
                  size: 30,
                  state: SigDeviceState(
                    device: badge ?? DeviceModel.source,
                    channel: 0,
                    lit: 1,
                    badge: false,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
        // Lives and coins scale down together on very narrow screens.
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                children: [
                  Semantics(
                    label: next == null
                        ? '$lives lives, full'
                        : '$lives lives, next life in $timer',
                    excludeSemantics: true,
                    child: _Pill(
                      palette: p,
                      icon: SigArt(size: 24, draw: (c) => SigIcons.heart(c, p)),
                      value: '$lives',
                      note: timer,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Semantics(
                    label: '$coins coins',
                    excludeSemantics: true,
                    child: _Pill(
                      palette: p,
                      icon: SigArt(size: 22, draw: (c) => SigIcons.coin(c, p)),
                      value: '$coins',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Semantics(
          container: true,
          button: true,
          label: 'Settings',
          onTap: onSettings,
          excludeSemantics: true,
          child: SigPressable(
            onTap: onSettings,
            child: _Disc(
              palette: p,
              child: SigArt(size: 26, draw: (c) => SigIcons.gear(c, p, p.text)),
            ),
          ),
        ),
      ],
    );
  }
}

/// A round glass button that reads over the lab artwork in both themes.
class _Disc extends StatelessWidget {
  const _Disc({
    required this.palette,
    required this.child,
    this.accent = false,
    this.frame,
  });

  final SignaturePalette palette;
  final Widget child;

  /// A current-coloured ring (the profile badge).
  final bool accent;
  final FrameLook? frame;

  @override
  Widget build(BuildContext context) => switch (frame) {
    null => _disc(),
    final look => CustomPaint(
      foregroundPainter: _FramePainter(look),
      child: _disc(),
    ),
  };

  Widget _disc() => Container(
    width: 48,
    height: 48,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: palette.surface,
      shape: BoxShape.circle,
      border: Border.all(
        color: accent ? palette.energyOf(0) : palette.surfaceEdge,
        width: accent ? 2.5 : 1.5,
      ),
      boxShadow: [
        BoxShadow(
          color: palette.shadow,
          blurRadius: 10,
          offset: const Offset(0, 3),
        ),
      ],
    ),
    child: child,
  );
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.palette,
    required this.icon,
    required this.value,
    this.note,
  });

  final SignaturePalette palette;
  final Widget icon;
  final String value;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final n = note;
    return Container(
      height: 38,
      padding: const EdgeInsets.fromLTRB(8, 0, 12, 0),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(SigRadii.button),
        border: Border.all(color: p.surfaceEdge),
        boxShadow: [
          BoxShadow(
            color: p.shadow,
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          icon,
          const SizedBox(width: 6),
          Text(
            value,
            style: SigType.counter.copyWith(color: p.text, fontSize: 20),
          ),
          if (n != null) ...[
            const SizedBox(width: 8),
            Text(n, style: SigType.label.copyWith(color: p.textMuted)),
          ],
        ],
      ),
    );
  }
}

class _FramePainter extends CustomPainter {
  _FramePainter(this.look);

  final FrameLook look;

  @override
  void paint(Canvas canvas, Size size) => paintFrameRing(
    canvas,
    size.center(Offset.zero),
    size.shortestSide / 2,
    look,
  );

  @override
  bool shouldRepaint(_FramePainter old) => old.look != look;
}
