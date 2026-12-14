import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snap_circuit/features/gameplay/player_controller.dart';
import 'package:snap_circuit/game/cosmetics/cosmetics_state.dart';

/// What the player has equipped (Phase 17.9, D-073); the defaults until
/// the save is loaded.
final equippedCosmeticsProvider = Provider<CosmeticsState>(
  (ref) =>
      ref.watch(playerControllerProvider).value?.player.cosmetics ??
      CosmeticsState.empty,
);
