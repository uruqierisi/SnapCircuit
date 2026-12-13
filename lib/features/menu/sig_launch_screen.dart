import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:snap_circuit/app/shell/sig_navigation.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/features/gameplay/player_controller.dart';
import 'package:snap_circuit/features/menu/sig_home_screen.dart';
import 'package:snap_circuit/features/menu/sig_menus.dart';
import 'package:snap_circuit/features/menu/sig_studio_intro.dart';
import 'package:snap_circuit/features/settings/preferences_controller.dart';

/// The cold-start sequence (D-060): the ElevateUrBox studio intro, a fade
/// to the SNAP CIRCUIT brand beat while the save finishes loading, then
/// the Home hub. It runs once per launch; returning from a level never
/// shows it again.
class SigLaunchScreen extends ConsumerStatefulWidget {
  const SigLaunchScreen({super.key});

  @override
  ConsumerState<SigLaunchScreen> createState() => _SigLaunchScreenState();
}

class _SigLaunchScreenState extends ConsumerState<SigLaunchScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _studio = AnimationController(
    vsync: this,
    duration: SigMotion.studio,
  );
  Timer? _beat;
  bool _branded = false;
  bool _beatDone = false;
  bool _left = false;

  @override
  void initState() {
    super.initState();
    unawaited(_studio.forward().whenComplete(_brand));
  }

  void _brand() {
    if (!mounted) return;
    setState(() => _branded = true);
    _beat = Timer(SigMotion.splash, () {
      _beatDone = true;
      _maybeLeave();
    });
  }

  @override
  void dispose() {
    _beat?.cancel();
    _studio.dispose();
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
    final still =
        ref.watch(preferencesControllerProvider).reducedMotion ||
        MediaQuery.disableAnimationsOf(context);
    final Widget stage = switch (state) {
      AsyncError(:final error) => SafeArea(
        key: const ValueKey('error'),
        child: Center(
          child: Text(
            'Could not load your progress.\n$error',
            textAlign: TextAlign.center,
            style: TextStyle(color: p.text),
          ),
        ),
      ),
      _ when !_branded => AnimatedBuilder(
        key: const ValueKey('studio'),
        animation: _studio,
        builder: (_, _) =>
            SigStudioIntro(progress: _studio.value, still: still),
      ),
      _ => SigSplash(key: const ValueKey('brand'), palette: p),
    };
    return Scaffold(
      backgroundColor: SigStudioIntro.palette.backgroundTop,
      // Sequential, not a cross-fade: the attribution is gone before the
      // brand appears, so the two never overlap.
      body: AnimatedSwitcher(
        duration: still ? Duration.zero : SigMotion.panelIn,
        switchInCurve: const Interval(0.5, 1, curve: Curves.easeOut),
        switchOutCurve: const Interval(0.5, 1, curve: Curves.easeIn),
        child: stage,
      ),
    );
  }
}
