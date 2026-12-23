import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snap_circuit/app/shell/hub_tab.dart';
import 'package:snap_circuit/app/shell/progress_provider.dart';
import 'package:snap_circuit/app/shell/sig_navigation.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/app/theme/cosmetic_looks.dart';
import 'package:snap_circuit/features/ads/power_charge/sig_power_charge_entry.dart';
import 'package:snap_circuit/features/celebrations/celebrations.dart';
import 'package:snap_circuit/features/connectivity/require_online.dart';
import 'package:snap_circuit/features/daily/sig_daily_entry.dart';
import 'package:snap_circuit/features/events/sig_events_entry.dart';
import 'package:snap_circuit/features/gameplay/player_controller.dart';
import 'package:snap_circuit/features/journey/sig_journey_entry.dart';
import 'package:snap_circuit/features/menu/sig_home_hub.dart';
import 'package:snap_circuit/features/menu/sig_hub_icons.dart';
import 'package:snap_circuit/features/menu/sig_save_recovery_notice.dart';
import 'package:snap_circuit/features/progression/sig_progress_screens.dart';
import 'package:snap_circuit/features/purchases/sig_unfinished_purchases.dart';
import 'package:snap_circuit/features/settings/feedback_provider.dart';
import 'package:snap_circuit/features/settings/preferences_controller.dart';
import 'package:snap_circuit/features/spin/sig_spin_entry.dart';
import 'package:snap_circuit/features/store/sig_store_screen.dart';
import 'package:snap_circuit/game/cosmetics/cosmetic_catalog.dart';
import 'package:snap_circuit/game/economy/overcharge_config.dart';
import 'package:snap_circuit/game/feel/visual_quality.dart';
import 'package:snap_circuit/game/progression/player_album.dart';
import 'package:snap_circuit/services/audio/music_scene.dart';
import 'package:snap_circuit/services/audio/sig_feedback.dart';
import 'package:snap_circuit/services/content/campaign_loader.dart';
import 'package:snap_circuit/shared/audio/home_shown_provider.dart';
import 'package:snap_circuit/shared/audio/music_scope.dart';
import 'package:snap_circuit/shared/quality/visual_quality_provider.dart';
import 'package:snap_circuit/shared/signature/sig_hub_bar.dart';

/// The hub (Phase 7, D-058; Store D-059): Store, Home, Levels and Devices behind one bottom
/// bar. Only the selected destination is built, so hidden screens never
/// animate. Back on Levels or Devices returns Home; back on Home leaves.
class SigHomeScreen extends ConsumerWidget {
  const SigHomeScreen({super.key});

  /// The bar's items; [newDevices] badges DEVICES with uncollected-view
  /// devices (Phase 17 album NEW markers).
  static List<SigHubItem> items(SignaturePalette p, {int newDevices = 0}) => [
    for (final tab in SigHubTab.values)
      (
        label: tab.label,
        icon: (on) => SigHubIcons.of(tab, p, selected: on),
        badge: tab == SigHubTab.devices && newDevices > 0
            ? '$newDevices NEW'
            : null,
      ),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = SigNavigation.paletteOf(context);
    final tab = ref.watch(hubTabProvider);
    final progress = ref.watch(progressViewProvider);
    final player = ref.watch(playerControllerProvider).value?.player;
    final newDevices = progress == null || player == null
        ? 0
        : player.newDevices(progress);
    void select(int i) {
      final next = SigHubTab.values[i];
      if (next == tab) return;
      ref.read(feedbackProvider).play(SigSound.ui);
      ref.read(hubTabProvider.notifier).select(next);
    }

    return PopScope(
      canPop: tab == SigHubTab.home,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) select(SigHubTab.home.index);
      },
      child: Scaffold(
        backgroundColor: p.backgroundTop,
        body: SigConnectionStartupCheck(
          child: SigUnfinishedPurchases(
            child: SigSaveRecoveryNotice(
              child: SigCelebrationGate(
                child: AnimatedSwitcher(
                  duration: SigMotion.tab,
                  child: KeyedSubtree(
                    key: ValueKey(tab),
                    child: switch (tab) {
                      SigHubTab.store => const SigStoreScreen(),
                      SigHubTab.home => const SigHomePage(),
                      SigHubTab.levels => const SigMapScreen(),
                      SigHubTab.devices => const SigCollectionScreen(),
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
        bottomNavigationBar: SigHubBar(
          palette: p,
          items: items(p, newDevices: newDevices),
          selected: tab.index,
          onSelect: select,
        ),
      ),
    );
  }
}

/// The Home destination bound to the real save: lives with the live
/// next-life countdown, coins, progress and PLAY.
class SigHomePage extends ConsumerStatefulWidget {
  const SigHomePage({super.key});

  @override
  ConsumerState<SigHomePage> createState() => _SigHomePageState();
}

class _SigHomePageState extends ConsumerState<SigHomePage> {
  Timer? _tick;
  bool _announced = false;

  /// Reports Home's first visible frame, which starts the music (D-101).
  /// A pushed route is laid out offstage for one frame first; that frame
  /// does not count.
  void _announce() {
    if (_announced) return;
    _announced = true;
    final offstage = ModalRoute.of(context)?.offstage ?? false;
    final binding = WidgetsBinding.instance;
    void shown(Duration _) {
      if (mounted) ref.read(homeShownProvider.notifier).markShown();
    }

    binding.addPostFrameCallback(
      offstage ? (_) => binding.addPostFrameCallback(shown) : shown,
    );
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  /// Ticks once a second only while a life is regenerating.
  void _keepTicking(bool regenerating) {
    if (!regenerating) {
      _tick?.cancel();
      _tick = null;
    } else {
      _tick ??= Timer.periodic(
        SigMotion.countdownTick,
        (_) => mounted ? setState(() {}) : null,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = SigNavigation.paletteOf(context);
    final progress = ref.watch(progressViewProvider);
    final campaign = ref.watch(campaignProvider).value;
    final player = ref.watch(playerControllerProvider).value?.player;
    final level = ref.watch(playLevelProvider);
    final calm =
        ref.watch(preferencesControllerProvider).reducedMotion ||
        MediaQuery.disableAnimationsOf(context);
    if (progress == null || campaign == null || player == null) {
      return ColoredBox(color: p.backgroundTop);
    }
    final config = ref.read(economyConfigProvider);
    final now = ref.read(clockProvider)();
    final lives = player.lives.refresh(
      nowMs: now,
      max: config.maxLives,
      regen: config.lifeRegen,
    );
    final next = lives.millisUntilNext(
      nowMs: now,
      max: config.maxLives,
      regen: config.lifeRegen,
    );
    _keepTicking(next != null);
    _announce();
    return MusicScope(
      scene: MusicScene.menu,
      child: SigHomeHub(
        palette: p,
        still: calm,
        decor: ref.watch(visualQualityProvider) == VisualQuality.full,
        data: (
          progress: progress,
          lives: lives.count,
          millisUntilNext: next,
          coins: player.wallet.balance,
          level: level ?? progress.current,
        ),
        onPlay: level == null
            ? null
            : () => unawaited(SigNavigation.play(context, ref, level)),
        onSettings: () => unawaited(SigNavigation.settings(context, ref)),
        onProfile: () => unawaited(SigNavigation.profile(context, ref)),
        badge: player.profile.badge,
        streak: OverchargeConfig.standard.shows(progress.completedLevels)
            ? player.overcharge
            : null,
        frame: CosmeticLooks.frame(
          player.cosmetics.equippedIn(CosmeticCategory.frame),
        ),
        onMascot: () => ref.read(feedbackProvider).play(SigSound.star),
        daily: SigDailyEntry(palette: p),
        journey: SigJourneyEntry(palette: p),
        events: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SigEventsEntry(palette: p),
            const SizedBox(height: 10),
            SigSpinEntry(palette: p),
            SigPowerChargeEntry(palette: p),
          ],
        ),
      ),
    );
  }
}
