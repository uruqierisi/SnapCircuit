import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snap_circuit/app/theme/app_theme.dart';
import 'package:snap_circuit/app/theme/system_bars.dart';
import 'package:snap_circuit/core/constants/app_constants.dart';
import 'package:snap_circuit/features/ads/ad_providers.dart';
import 'package:snap_circuit/features/analytics/analytics_providers.dart';
import 'package:snap_circuit/features/menu/sig_launch_screen.dart';
import 'package:snap_circuit/features/settings/feedback_provider.dart';
import 'package:snap_circuit/features/settings/preferences_controller.dart';
import 'package:snap_circuit/features/settings/theme_mode_controller.dart';
import 'package:snap_circuit/services/audio/music_player.dart';
import 'package:snap_circuit/shared/audio/home_shown_provider.dart';
import 'package:snap_circuit/shared/quality/visual_quality_provider.dart';

/// Root widget. Owns theming, stops sound when the app is hidden and
/// plays the optional music only once Home has appeared (D-101), while the
/// app is visible and Music is on;
/// navigation is plain [Navigator] (D-006): splash, then the main menu.
class SnapCircuitApp extends ConsumerStatefulWidget {
  const SnapCircuitApp({super.key});

  @override
  ConsumerState<SnapCircuitApp> createState() => _SnapCircuitAppState();
}

class _SnapCircuitAppState extends ConsumerState<SnapCircuitApp> {
  late final AppLifecycleListener _lifecycle;

  /// False while the app is out of the tree. `mounted` stays true while an
  /// element is deactivated, and a lifecycle event can arrive then (seen on
  /// the OPPO A72 when the app was replaced); `ref` must not be used.
  bool _active = true;

  /// Steady decoration yields when frames run long (Phase 18F, PERF-004).
  late final VisualQualityMonitor _quality = VisualQualityMonitor(
    () => ref.read(visualQualityProvider.notifier),
  );

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onHide: _silence,
      onPause: _silence,
      onShow: _syncMusic,
      onResume: _syncMusic,
    );
    ref.listenManual(
      preferencesControllerProvider.select((p) => p.music),
      (_, _) => _syncMusic(),
    );
    ref.listenManual(homeShownProvider, (_, _) => _syncMusic());
    // Local measurements (Phase 13); nothing leaves the device.
    ref.read(analyticsObserverProvider);
    _quality.start();
  }

  void _silence() {
    if (!_active) return;
    final live = ref.read(feedbackOutputProvider);
    if (live != null) unawaited(live.stopAll());
    final music = ref.read(musicPlayerProvider);
    if (music != null) unawaited(music.pause());
  }

  /// Music plays while the app is visible and the player wants it, but
  /// never before Home: resuming during the splash stays silent.
  void _syncMusic() {
    if (!_active || !ref.read(homeShownProvider)) return;
    final music = ref.read(musicPlayerProvider);
    if (music == null) return;
    final visible = switch (SchedulerBinding.instance.lifecycleState) {
      AppLifecycleState.resumed || AppLifecycleState.inactive || null => true,
      _ => false,
    };
    final on = ref.read(preferencesControllerProvider).music && visible;
    unawaited(on ? music.play() : music.pause());
  }

  @override
  void deactivate() {
    _active = false;
    _quality.stop();
    super.deactivate();
  }

  @override
  void activate() {
    super.activate();
    _active = true;
    _quality.start();
  }

  @override
  void dispose() {
    _quality.stop();
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeModeControllerProvider);
    return MaterialApp(
      navigatorKey: rootNavigatorKey,
      title: AppConstants.displayName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      // Status and navigation bar icons follow the theme; dark overlays
      // override it while they are on screen (Phase 18B).
      builder: (context, child) =>
          SigSystemBarsRegion.theme(context, child ?? const SizedBox.shrink()),
      home: const SigLaunchScreen(),
    );
  }
}
