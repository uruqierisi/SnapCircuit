import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:snap_circuit/app/shell/sig_navigation.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/features/gameplay/player_controller.dart';
import 'package:snap_circuit/features/menu/sig_home_screen.dart';
import 'package:snap_circuit/features/menu/sig_menus.dart';

/// The splash: shown while the save loads, for at least the brand beat,
/// then replaced by the main menu.
class SigLaunchScreen extends ConsumerStatefulWidget {
  const SigLaunchScreen({super.key});

  @override
  ConsumerState<SigLaunchScreen> createState() => _SigLaunchScreenState();
}

class _SigLaunchScreenState extends ConsumerState<SigLaunchScreen> {
  Timer? _beat;
  bool _beatDone = false;
  bool _left = false;

  @override
  void initState() {
    super.initState();
    _beat = Timer(SigMotion.splash, () {
      _beatDone = true;
      _maybeLeave();
    });
  }

  @override
  void dispose() {
    _beat?.cancel();
    super.dispose();
  }

  void _maybeLeave() {
    if (!mounted || _left || !_beatDone) return;
    if (!ref.read(playerControllerProvider).hasValue) return;
    _left = true;
    unawaited(
      Navigator.of(context).pushReplacement(
        PageRouteBuilder<void>(
          pageBuilder: (_, _, _) => const SigHomeScreen(),
          transitionDuration: SigMotion.panelIn,
          transitionsBuilder: (_, a, _, child) =>
              FadeTransition(opacity: a, child: child),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(playerControllerProvider);
    if (state.hasValue) scheduleMicrotask(_maybeLeave);
    final p = SigNavigation.paletteOf(context);
    return Scaffold(
      backgroundColor: p.backgroundTop,
      body: switch (state) {
        AsyncError(:final error) => SafeArea(
          child: Center(
            child: Text(
              'Could not load your progress.\n$error',
              textAlign: TextAlign.center,
              style: TextStyle(color: p.text),
            ),
          ),
        ),
        _ => SigSplash(palette: p),
      },
    );
  }
}
