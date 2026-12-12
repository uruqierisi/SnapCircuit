import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:snap_circuit/core/constants/app_constants.dart';
import 'package:snap_circuit/features/settings/theme_mode_controller.dart';
import 'package:snap_circuit/game/engine/smoke_test_game.dart';

/// Phase 0 environment-verification screen. NOT the production UI.
///
/// Verifies: Flutter rendering, Flame GameWidget rendering, Flame input,
/// and Light/Dark theme switching.
class SmokeTestScreen extends ConsumerStatefulWidget {
  const SmokeTestScreen({super.key});

  static const Key themeToggleKey = Key('smoke.themeToggle');
  static const Key gameViewKey = Key('smoke.gameView');
  static const Key tapCountKey = Key('smoke.tapCount');

  @override
  ConsumerState<SmokeTestScreen> createState() => _SmokeTestScreenState();
}

class _SmokeTestScreenState extends ConsumerState<SmokeTestScreen> {
  late final SmokeTestGame _game = SmokeTestGame(
    tileColor: const Color(0xFF00B8D4),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _game.updateTileColor(Theme.of(context).colorScheme.primary);
  }

  @override
  void dispose() {
    _game.disposeResources();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppConstants.displayName),
        actions: [
          IconButton(
            key: SmokeTestScreen.themeToggleKey,
            tooltip: isDark ? 'Switch to Light Mode' : 'Switch to Dark Mode',
            icon: Icon(isDark ? Icons.light_mode : Icons.dark_mode),
            onPressed: () => ref
                .read(themeModeControllerProvider.notifier)
                .toggle(theme.brightness),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 16),
            Text(AppConstants.tagline, style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              'Phase 0 smoke test — tap the square',
              style: theme.textTheme.bodySmall,
            ),
            Expanded(
              child: GameWidget<SmokeTestGame>(
                key: SmokeTestScreen.gameViewKey,
                game: _game,
              ),
            ),
            ValueListenableBuilder<int>(
              valueListenable: _game.tapCount,
              builder: (context, count, _) => Text(
                'Flame taps: $count',
                key: SmokeTestScreen.tapCountKey,
                style: theme.textTheme.bodyLarge,
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
