import 'dart:async';

import 'package:snap_circuit/features/ads/power_charge/power_charge_flow.dart';
import 'package:snap_circuit/features/celebrations/celebrations.dart';
import 'package:snap_circuit/features/gameplay/sig_gameplay_flow.dart';

/// Milestone celebrations in a level (Phase 11.5, D-065): after the
/// victory sequence (whose rewards are already saved), and again at NEXT
/// in case the player skipped ahead. Never during play. At NEXT, once
/// they are done, POWER CHARGE may open by itself (Phase 18E, D-094).
mixin SigGameplayCelebrations on SigGameplayFlow {
  @override
  void onVictoryShown() {
    if (!isChallenge) ref.read(powerChargeRoundsProvider.notifier).won();
    unawaited(celebratePending(context, ref));
  }

  @override
  Future<bool> beforeBreak() async {
    await celebratePending(context, ref);
    if (!mounted) return false;
    return powerChargeAtBreak(context, ref);
  }
}
