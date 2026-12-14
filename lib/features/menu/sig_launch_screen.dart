import 'dart:async';
import 'dart:ui' as ui show Image;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/app/art/device_rasters.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/features/gameplay/player_controller.dart';
import 'package:snap_circuit/features/menu/intro/sig_startup_intro.dart';
import 'package:snap_circuit/features/menu/sig_home_screen.dart';
import 'package:snap_circuit/features/menu/sig_menus.dart';
import 'package:snap_circuit/features/settings/preferences_controller.dart';

/// The cold start (D-062): one cinematic timeline from the ElevateUrBox
/// title to the official logo, then a fade into the Home hub. The save
/// loads in parallel; the intro never waits artificially, and Home only
/// waits for the save if it is slower than the animation. It runs once
/// per launch: returning from a level never shows it again.
class SigLaunchScreen extends ConsumerStatefulWidget {
  const SigLaunchScreen({super.key});

  @override
  ConsumerState<SigLaunchScreen> createState() => _SigLaunchScreenState();
}

class _SigLaunchScreenState extends ConsumerState<SigLaunchScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _time = AnimationController(
    vsync: this,
    duration: SigMotion.intro,
  );
  final ValueNotifier<double> _still = ValueNotifier(0.22);
  ImageStream? _stream;
  late final ImageStreamListener _onLogo = ImageStreamListener(
    (info, _) => setState(() => _logo = info.image),
  );
  ui.Image? _logo;
  Timer? _stillTimer;
  bool? _reduced;
  bool _played = false;
  bool _left = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _stream ??= const AssetImage(
      SigLogo.dark,
    ).resolve(createLocalImageConfiguration(context))..addListener(_onLogo);
    if (_reduced != null) return;
    unawaited(_preloadArt());
    final reduced = _reduced =
        ref.read(preferencesControllerProvider).reducedMotion ||
        MediaQuery.disableAnimationsOf(context);
    if (reduced) {
      _stillTimer = Timer(SigMotion.introStill, () {
        _still.value = 1;
        _stillTimer = Timer(SigMotion.introStill, _finish);
      });
    } else {
      unawaited(_time.forward().whenComplete(_finish));
    }
  }

  /// Device art and the Home layers decode while the intro plays (it is
  /// far longer than the decode), so Home does not pop in. The intro never
  /// waits for them: a slow or failed decode only means a late image or the
  /// code-drawn fallback.
  Future<void> _preloadArt() async {
    final dark = Theme.of(context).brightness == Brightness.dark;
    try {
      await Future.wait([
        DeviceRasters.load(),
        ArtAssets.precacheHome(context, dark: dark),
      ]);
    } on Exception catch (e) {
      debugPrint('art preload failed: $e');
    }
  }

  void _finish() {
    _played = true;
    _maybeLeave();
  }

  @override
  void dispose() {
    _stillTimer?.cancel();
    _stream?.removeListener(_onLogo);
    _time.dispose();
    _still.dispose();
    super.dispose();
  }

  void _maybeLeave() {
    if (!mounted || _left || !_played) return;
    if (!ref.read(playerControllerProvider).hasValue) return;
    _left = true;
    unawaited(
      Navigator.of(context).pushReplacement(
        PageRouteBuilder<void>(
          pageBuilder: (_, _, _) => const SigHomeScreen(),
          transitionDuration: (_reduced ?? false)
              ? Duration.zero
              : SigMotion.introExit,
          transitionsBuilder: (_, a, _, child) => FadeTransition(
            opacity: CurvedAnimation(parent: a, curve: Curves.easeOut),
            child: child,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(playerControllerProvider);
    if (state.hasValue) scheduleMicrotask(_maybeLeave);
    const p = SigStartupIntro.palette;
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
        _ => SigStartupIntro(
          time: (_reduced ?? false) ? _still : _time,
          logo: _logo,
          still: _reduced ?? false,
        ),
      },
    );
  }
}
