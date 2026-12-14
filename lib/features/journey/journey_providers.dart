import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snap_circuit/game/economy/journey_rewards.dart';
import 'package:snap_circuit/game/economy/power_spin.dart';

/// The Journey Rewards track (Phase 17, D-072); tests may override it.
final journeyRewardsProvider = Provider<JourneyRewards>(
  (ref) => JourneyRewards.standard,
);

/// The Daily Power Spin wheel (Phase 17, D-072).
final powerSpinProvider = Provider<PowerSpinConfig>(
  (ref) => PowerSpinConfig.standard,
);

/// Randomness for the Power Spin draw; tests substitute a seeded one.
final spinRandomProvider = Provider<math.Random>((ref) => math.Random());
