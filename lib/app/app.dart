import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snap_circuit/app/theme/app_theme.dart';
import 'package:snap_circuit/core/constants/app_constants.dart';
import 'package:snap_circuit/features/ads/ad_providers.dart';
import 'package:snap_circuit/features/analytics/analytics_providers.dart';
import 'package:snap_circuit/features/menu/sig_launch_screen.dart';
import 'package:snap_circuit/features/settings/feedback_provider.dart';
import 'package:snap_circuit/features/settings/theme_mode_controller.dart';

/// Root widget. Owns theming and stops sound when the app is hidden;
/// navigation is plain [Navigator] (D-006): splash, then the main menu.
class SnapCircuitApp extends ConsumerStatefulWidget {
  const SnapCircuitApp({super.key});

  @override
  ConsumerState<SnapCircuitApp> createState() => _SnapCircuitAppState();
}

class _SnapCircuitAppState extends ConsumerState<SnapCircuitApp> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onHide: _silence, onPause: _silence);
    // Local measurements (Phase 13); nothing leaves the device.
    ref.read(analyticsObserverProvider);
  }

  void _silence() {
    final live = ref.read(feedbackOutputProvider);
    if (live != null) unawaited(live.stopAll());
  }

  @override
  void dispose() {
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
      home: const SigLaunchScreen(),
    );
  }
}
