import 'dart:async';

import 'package:snap_circuit/features/celebrations/celebrations.dart';
import 'package:snap_circuit/features/gameplay/sig_gameplay_flow.dart';

/// Milestone celebrations in a level (Phase 11.5, D-065): after the
/// victory sequence (whose rewards are already saved), and again at NEXT
/// in case the player skipped ahead. Never during play.
mixin SigGameplayCelebrations on SigGameplayFlow {
  @override
  void onVictoryShown() => unawaited(celebratePending(context, ref));

  @override
  Future<void> beforeBreak() => celebratePending(context, ref);
}
