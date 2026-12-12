import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:snap_circuit/app/theme/app_theme.dart';
import 'package:snap_circuit/core/constants/app_constants.dart';
import 'package:snap_circuit/features/gameplay/gameplay_screen.dart';
import 'package:snap_circuit/features/settings/theme_mode_controller.dart';

/// Root widget. Owns theming; navigation is plain [Navigator] for now
/// (see docs/DECISIONS.md, D-006).
class SnapCircuitApp extends ConsumerWidget {
  const SnapCircuitApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeControllerProvider);

    return MaterialApp(
      title: AppConstants.displayName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      // Phase 5: the board opens directly. Menus and the level map arrive
      // in Phase 6.
      home: const GameplayScreen(),
    );
  }
}
