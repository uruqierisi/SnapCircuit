import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snap_circuit/services/audio/music_player.dart';
import 'package:snap_circuit/services/audio/music_scene.dart';

/// Tells the music where the player is (Phase 18F §14.2). Only the scope
/// of the route on top speaks, so a screen rebuilding under another one
/// never pulls the music back; returning to a screen re-applies its scene.
class MusicScope extends ConsumerWidget {
  const MusicScope({required this.scene, required this.child, super.key});

  final MusicScene scene;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Depends on the route, so this rebuilds when it becomes current.
    final current = ModalRoute.of(context)?.isCurrent ?? true;
    if (current) {
      final music = ref.read(musicPlayerProvider);
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => music?.setScene(scene),
      );
    }
    return child;
  }
}
