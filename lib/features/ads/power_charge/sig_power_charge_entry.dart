import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/features/ads/ad_providers.dart';
import 'package:snap_circuit/features/ads/power_charge/power_charge_flow.dart';
import 'package:snap_circuit/features/ads/sig_watch_earn.dart';
import 'package:snap_circuit/features/daily/daily_providers.dart';
import 'package:snap_circuit/features/daily/sig_rail_button.dart';
import 'package:snap_circuit/features/gameplay/player_controller.dart';
import 'package:snap_circuit/features/settings/feedback_provider.dart';
import 'package:snap_circuit/game/progression/player_power_charge.dart';
import 'package:snap_circuit/services/audio/sig_feedback.dart';
import 'package:snap_circuit/shared/signature/sig_ink.dart';

/// POWER CHARGE on the Home rail (Phase 18E): a small generator whose
/// three chambers show today's charges, with a dot while some remain.
/// Hidden without a provider that can show videos (every release build
/// today). With the event switched off, the Phase 11 Watch & Earn entry
/// shows instead.
class SigPowerChargeEntry extends ConsumerWidget {
  const SigPowerChargeEntry({required this.palette, super.key});

  final SignaturePalette palette;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = palette;
    final config = ref.watch(adConfigProvider);
    if (!config.powerCharge.enabled) return SigWatchEarnEntry(palette: p);
    final player = ref.watch(playerControllerProvider).value?.player;
    if (player == null ||
        !player.powerChargeOn(config) ||
        !ref.watch(adServiceProvider).isLive) {
      return const SizedBox.shrink();
    }
    final today = localDayAt(ref.read(clockProvider)());
    final status = player.powerChargeStatus(config, today);
    final left = status.remaining;
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: SigRailButton(
        palette: p,
        label: 'CHARGE',
        semantics: left == 0
            ? 'Power charge, fully charged today'
            : 'Power charge, $left of ${status.chambers} charges left today',
        dot: left > 0,
        draw: (c) => drawGenerator(c, p, status.charged, status.chambers),
        onTap: () {
          ref.read(feedbackProvider).play(SigSound.ui);
          unawaited(openPowerCharge(context, ref));
        },
      ),
    );
  }
}

/// The POWER CHARGE icon in unit space (-1…1): a core above three glass
/// chambers, [charged] of [chambers] full of energy.
void drawGenerator(Canvas c, SignaturePalette p, int charged, int chambers) {
  final energy = p.energyOf(0);
  final ink = SigInk(c, p)
    ..glow(const Offset(0, -0.5), 0.55, energy, charged / math.max(1, chambers))
    ..solid(SigInk.circle(0, -0.52, 0.3), p.gold)
    ..solid(
      SigInk.circle(0, -0.52, 0.2),
      SigInk.mix(p.groove, energy, charged / math.max(1, chambers)),
      light: 0.5,
    )
    ..solid(SigInk.rr(-0.9, 0.62, 1.8, 0.2, 0.06), p.gold);
  for (var i = 0; i < chambers; i++) {
    final x = -0.62 + i * 1.24 / math.max(1, chambers - 1);
    ink.solid(SigInk.rr(x - 0.17, -0.12, 0.34, 0.76, 0.08), p.surfaceEdge);
    final full = i < charged;
    ink.solid(
      SigInk.rr(x - 0.11, full ? -0.04 : 0.46, 0.22, full ? 0.62 : 0.12, 0.05),
      full ? energy : p.groove,
      light: full ? 0.45 : 0.1,
    );
  }
}
