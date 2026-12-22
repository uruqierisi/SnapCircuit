import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/app/theme/cosmetic_looks.dart';
import 'package:snap_circuit/features/menu/island/island_layout.dart';
import 'package:snap_circuit/features/menu/island/sig_island_scene.dart';
import 'package:snap_circuit/features/menu/sig_home_top_bar.dart';
import 'package:snap_circuit/features/menu/sig_menu_parts.dart';
import 'package:snap_circuit/game/board/sig_device_art.dart';
import 'package:snap_circuit/game/progression/overcharge_state.dart';
import 'package:snap_circuit/game/progression/progress_view.dart';
import 'package:snap_circuit/shared/signature/sig_next_device_line.dart';
import 'package:snap_circuit/shared/signature/sig_overcharge_meter.dart';
import 'package:snap_circuit/shared/signature/sig_shine.dart';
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

/// The Home Hub (Phase 7; redesigned in the owner update, D-060): the
/// player's power laboratory fills the screen and grows with the
/// campaign. Over it sit the profile, lives with the live countdown,
/// coins and Settings; the current sector's progress; the next device to
/// earn; and one loud PLAY with the real level. Navigation lives in the
/// hub's bottom bar. The attribution is shown at launch, not here.
class SigHomeHub extends StatelessWidget {
  const SigHomeHub({
    required this.palette,
    required this.data,
    required this.onPlay,
    required this.onSettings,
    this.onProfile,
    this.badge,
    this.frame,
    this.daily,
    this.events,
    this.journey,
    this.onMascot,
    this.streak,
    this.still = false,
    this.decor = true,
    super.key,
  });

  final SignaturePalette palette;
  final SigHubData data;
  final VoidCallback? onPlay;
  final VoidCallback onSettings;

  /// Opens the Player Profile (Phase 8); hidden when null.
  final VoidCallback? onProfile;

  /// The profile badge device (null: the power source).
  final DeviceModel? badge;

  /// The equipped profile frame around the badge.
  final FrameLook? frame;

  /// The daily entry points (Phase 9), on the left over the lab.
  final Widget? daily;

  /// The power events and Watch & Earn entries (Phases 10–11), on the
  /// right over the lab.
  final Widget? events;

  /// Journey Rewards and the next device (Phase 17); replaces the plain
  /// next-device card when given.
  final Widget? journey;

  /// The player tapped Ohmi, the island robot (a little reaction sound).
  final VoidCallback? onMascot;

  /// The OVERCHARGE win streak (Phase 18F): a compact meter above PLAY,
  /// once the player has had a streak; null hides it.
  final OverchargeState? streak;

  /// Reduced motion: the island holds still.
  final bool still;

  /// False while frames run long (PERF-004): the island holds still too.
  final bool decor;

  /// Below this height Home uses its short layout.
  static const double shortHeight = 640;

  /// Below this usable height Home also drops the next-device card (the
  /// same information is on the Levels tab).
  static const double crampedHeight = 540;

  /// The height the phone leaves to Home: its height minus the status
  /// bar and system navigation insets.
  /// Read from the [View]: a [SafeArea] above a card has already removed
  /// the insets from its [MediaQuery].
  static double usableHeight(BuildContext context) {
    final view = View.of(context);
    final insets = view.viewPadding.top + view.viewPadding.bottom;
    return (view.physicalSize.height - insets) / view.devicePixelRatio;
  }

  /// Whether Home must use its most compact cards.
  static bool isCramped(BuildContext context) =>
      usableHeight(context) < crampedHeight;

  /// The largest text scale Home uses on a short phone.
  static const double shortTextScale = 1.15;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final d = data;
    // Short phones (320 × 568): tighter gaps, a lower PLAY, and the
    // OVERCHARGE meter only in the victory (Phase 18F §20).
    // The height the phone really leaves to Home: status bar and system
    // navigation insets taken off (Phase 18F.1 §17: a 568 dp phone with
    // a status bar and a navigation bar overflowed).
    final short = usableHeight(context) < shortHeight;
    // Smaller still: the next-device card gives way to PLAY.
    final cramped = isCramped(context);
    // A short phone with large text: tighter gaps, and text capped at
    // [shortTextScale] so every card still fits (Phase 18F §20, F-15).
    final tight =
        cramped || short && MediaQuery.textScalerOf(context).scale(10) > 10.5;
    final shortcuts = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [?daily, const Spacer(), ?events],
    );
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: short ? shortTextScale : double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          SigIslandScene(
            progress: IslandProgress.of(d.progress),
            dark: p.dark,
            still: still || !decor,
            onMascotTap: onMascot,
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                children: [
                  SizedBox(height: tight ? 4 : 8),
                  SigHubTopBar(
                    palette: p,
                    lives: d.lives,
                    millisUntilNext: d.millisUntilNext,
                    coins: d.coins,
                    onSettings: onSettings,
                    onProfile: onProfile,
                    badge: badge,
                    frame: frame,
                  ),
                  SizedBox(height: tight ? 6 : 10),
                  SigGlass(
                    palette: p,
                    child: SigMenuProgress(palette: p, progress: d.progress),
                  ),
                  SizedBox(height: short ? 6 : 12),
                  // On a cramped phone the shortcut columns may shrink a
                  // little rather than push PLAY off the screen.
                  if (cramped)
                    Flexible(
                      flex: 8,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.topCenter,
                        child: SizedBox(
                          width: MediaQuery.sizeOf(context).width - 32,
                          child: shortcuts,
                        ),
                      ),
                    )
                  else
                    shortcuts,
                  const Spacer(),
                  if (journey case final j?)
                    j
                  else if (!cramped)
                    SigGlass(
                      palette: p,
                      child: SigNextDevice(palette: p, progress: d.progress),
                    ),
                  if (streak case final s? when s.best > 0 && !short) ...[
                    const SizedBox(height: 8),
                    SigGlass(
                      palette: p,
                      child: Center(
                        child: SigOverchargeMeter(
                          palette: p,
                          stage: s.stage,
                          compact: true,
                        ),
                      ),
                    ),
                  ],
                  SizedBox(height: short ? 6 : 10),
                  SigShine(
                    glint: p.core,
                    enabled: !still && onPlay != null,
                    child: SigButton(
                      palette: p,
                      label: 'PLAY  ·  LEVEL ${d.level}',
                      onPressed: onPlay,
                      height: cramped ? 52 : (short ? 56 : 64),
                      colour: p.success,
                    ),
                  ),
                  SizedBox(height: tight ? 8 : 14),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A glass card that keeps text readable over the lab artwork.
class SigGlass extends StatelessWidget {
  const SigGlass({required this.palette, required this.child, super.key});

  final SignaturePalette palette;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
    decoration: BoxDecoration(
      color: palette.surface.withValues(alpha: 0.94),
      borderRadius: BorderRadius.circular(SigRadii.button),
      border: Border.all(color: palette.surfaceEdge),
      boxShadow: [
        BoxShadow(
          color: palette.shadow,
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ],
    ),
    child: child,
  );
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
    final all = progress.collectableDevices;
    final next = progress.nextDevice;
    final done = next == null;
    final (device, at) = next ?? (DeviceModel.circuitCore, progress.levels);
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
            child: done
                ? Text(
                    'ALL $all DEVICES POWERED',
                    style: SigType.label.copyWith(color: p.textMuted),
                    overflow: TextOverflow.ellipsis,
                  )
                : SigNextDeviceLine(
                    name: device.label,
                    level: at,
                    style: SigType.label.copyWith(color: p.textMuted),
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
