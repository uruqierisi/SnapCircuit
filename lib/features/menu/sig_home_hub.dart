import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/features/menu/sig_menu_parts.dart';
import 'package:snap_circuit/features/menu/sig_menus.dart';
import 'package:snap_circuit/game/board/board_scene.dart';
import 'package:snap_circuit/game/board/sig_board_game.dart';
import 'package:snap_circuit/game/board/sig_device_art.dart';
import 'package:snap_circuit/game/progression/campaign_sectors.dart';
import 'package:snap_circuit/game/progression/progress_view.dart';
import 'package:snap_circuit/shared/signature/sig_icons.dart';
import 'package:snap_circuit/shared/signature/sig_ink.dart';
import 'package:snap_circuit/shared/signature/sig_layers.dart';
import 'package:snap_circuit/shared/signature/sig_panels.dart';
import 'package:snap_circuit/shared/signature/sig_power_field.dart';
import 'package:snap_circuit/shared/signature/sig_pressable.dart';
import 'package:snap_circuit/shared/signature/sig_widgets.dart';

/// Everything the Home Hub shows, from real player state. [level] is what
/// PLAY opens (a saved attempt, else the current level);
/// [millisUntilNext] is the next life's countdown, null when full.
typedef SigHubData = ({
  ProgressView progress,
  int lives,
  int? millisUntilNext,
  int coins,
  int level,
});

/// The Home Hub (Phase 7): the logo, a live substation whose conduits
/// feed the hero board (real engine, real renderer), campaign progress,
/// the next device to earn, one loud PLAY and the attribution footer.
/// Navigation to Levels and Devices lives in the hub's bottom bar.
class SigHomeHub extends StatefulWidget {
  const SigHomeHub({
    required this.palette,
    required this.hero,
    required this.data,
    required this.onPlay,
    required this.onSettings,
    this.onProfile,
    this.badge,
    this.still = false,
    super.key,
  });

  final SignaturePalette palette;

  /// A solved board shown as the hero (never the level about to be played).
  final BoardScene hero;
  final SigHubData data;
  final VoidCallback? onPlay;
  final VoidCallback onSettings;

  /// Opens the Player Profile (Phase 8); hidden when null.
  final VoidCallback? onProfile;

  /// The profile badge device (null: the power source).
  final DeviceModel? badge;

  /// Reduced motion: the environment holds still.
  final bool still;

  @override
  State<SigHomeHub> createState() => _SigHomeHubState();
}

class _SigHomeHubState extends State<SigHomeHub> {
  late final SigBoardGame _game = SigBoardGame(
    scene: widget.hero,
    palette: widget.palette,
    pixelRatio:
        WidgetsBinding.instance.platformDispatcher.views.first.devicePixelRatio,
  );

  @override
  void didUpdateWidget(SigHomeHub old) {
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
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              children: [
                const SizedBox(height: 8),
                SigHubTopBar(
                  palette: p,
                  lives: d.lives,
                  millisUntilNext: d.millisUntilNext,
                  coins: d.coins,
                  onSettings: widget.onSettings,
                  onProfile: widget.onProfile,
                  badge: widget.badge,
                ),
                SigLogo(palette: p, width: 200),
                Expanded(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ExcludeSemantics(
                        child: widget.still
                            ? SigPowerField(palette: p, time: 0, still: true)
                            : SigClock(
                                builder: (context, t) =>
                                    SigPowerField(palette: p, time: t),
                              ),
                      ),
                      FractionallySizedBox(
                        widthFactor: SigPowerFieldPainter.heroWidth,
                        heightFactor: SigPowerFieldPainter.heroHeight,
                        child: ExcludeSemantics(child: GameWidget(game: _game)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                SigMenuProgress(palette: p, progress: d.progress),
                const SizedBox(height: 10),
                SigNextDevice(palette: p, progress: d.progress),
                const SizedBox(height: 12),
                SigButton(
                  palette: p,
                  label: 'PLAY  ·  LEVEL ${d.level}',
                  onPressed: widget.onPlay,
                  height: 64,
                  colour: p.success,
                ),
                const SizedBox(height: 12),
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

/// Lives (with the next life's countdown), coins and Settings.
class SigHubTopBar extends StatelessWidget {
  const SigHubTopBar({
    required this.palette,
    required this.lives,
    required this.millisUntilNext,
    required this.coins,
    required this.onSettings,
    this.onProfile,
    this.badge,
    super.key,
  });

  final SignaturePalette palette;
  final int lives;
  final int? millisUntilNext;
  final int coins;
  final VoidCallback onSettings;
  final VoidCallback? onProfile;
  final DeviceModel? badge;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final next = millisUntilNext;
    final timer = next == null ? 'FULL' : SigOutOfLives.countdown(next);
    return Row(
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
        const SizedBox(width: 10),
        Semantics(
          label: '$coins coins',
          excludeSemantics: true,
          child: _Pill(
            palette: p,
            icon: SigArt(size: 22, draw: (c) => SigIcons.coin(c, p)),
            value: '$coins',
          ),
        ),
        const Spacer(),
        if (onProfile case final open?)
          Semantics(
            container: true,
            button: true,
            label: 'Profile',
            onTap: open,
            excludeSemantics: true,
            child: SigPressable(
              onTap: open,
              child: SizedBox.square(
                dimension: 48,
                child: Center(
                  child: SigDeviceView(
                    palette: p,
                    size: 32,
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
          ),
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

/// The device the current sector's milestone reveals, as a silhouette
/// until it is earned; "every device collected" once the campaign is done.
class SigNextDevice extends StatelessWidget {
  const SigNextDevice({
    required this.palette,
    required this.progress,
    super.key,
  });

  final SignaturePalette palette;
  final ProgressView progress;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final all = DeviceModel.collectable.length;
    final done = progress.revealedDevices >= all;
    final sector = CampaignSectors.sectorOf(progress.current);
    final device = CampaignSectors.milestoneDevice(sector);
    final at = CampaignSectors.milestoneLevel(sector);
    final text = done
        ? 'ALL $all DEVICES POWERED'
        : 'NEXT DEVICE · ${device.label.toUpperCase()} · LEVEL $at';
    return Semantics(
      label: done
          ? 'All $all devices collected'
          : 'Next device ${device.label}, at level $at',
      excludeSemantics: true,
      child: Row(
        children: [
          SigDeviceView(
            palette: p,
            size: 28,
            state: SigDeviceState(
              device: device,
              channel: 1,
              lit: done ? 1 : 0,
              badge: false,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: SigType.label.copyWith(color: p.textMuted),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Text(
            '${progress.revealedDevices}/$all',
            style: SigType.label.copyWith(color: p.text),
          ),
        ],
      ),
    );
  }
}
