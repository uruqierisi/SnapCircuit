import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/features/daily/sig_daily_sheet.dart';
import 'package:snap_circuit/features/events/crate_layers.dart';
import 'package:snap_circuit/features/events/sig_crate_layered.dart';
import 'package:snap_circuit/features/events/sig_event_card.dart';
import 'package:snap_circuit/features/events/sig_event_icons.dart';
import 'package:snap_circuit/game/events/energy_crate.dart';
import 'package:snap_circuit/game/progression/player_events.dart';
import 'package:snap_circuit/game/progression/reward_delta.dart';
import 'package:snap_circuit/shared/signature/sig_button.dart';

/// The power events on Home (Phase 10, D-063): every running event, and
/// ended ones whose crates are still waiting. Nothing pops up by itself.
class SigEventsSheet extends StatelessWidget {
  const SigEventsSheet({
    required this.palette,
    required this.views,
    required this.now,
    required this.onCrate,
    required this.onClose,
    super.key,
  });

  final SignaturePalette palette;
  final List<EventView> views;

  /// Local wall time, for the countdowns.
  final DateTime now;

  /// A crate to open: event id and milestone index.
  final void Function(String id, int index) onCrate;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return SigSheetFrame(
      palette: p,
      children: [
        Text(
          'POWER EVENTS',
          textAlign: TextAlign.center,
          style: SigType.headline.copyWith(color: p.text, fontSize: 26),
        ),
        const SizedBox(height: 4),
        Text(
          'Play levels to charge them. Every crate shows what is inside.',
          textAlign: TextAlign.center,
          style: SigType.body.copyWith(color: p.textMuted),
        ),
        const SizedBox(height: 14),
        if (views.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Text(
              'No events right now. New ones start soon.',
              textAlign: TextAlign.center,
              style: SigType.body.copyWith(color: p.textMuted),
            ),
          ),
        for (final v in views) ...[
          SigEventCard(
            palette: p,
            view: v,
            timeLeft: eventTimeLeft(v, now),
            onCrate: (i) => onCrate(v.event.id, i),
          ),
          const SizedBox(height: 10),
        ],
        SigButton.secondary(palette: p, label: 'CLOSE', onPressed: onClose),
      ],
    );
  }
}

/// An Energy Crate before it opens: the layered crate, resting with a
/// soft breath, and its published contents. OPEN CRATE asks [onOpen] to
/// pay and save the crate; only then does [onOpened] run the opening
/// cinematic with exactly what was saved (Phase 18B).
class SigCrateSheet extends StatefulWidget {
  const SigCrateSheet({
    required this.palette,
    required this.crate,
    required this.onOpen,
    required this.onOpened,
    required this.onClose,
    super.key,
  });

  final SignaturePalette palette;
  final EnergyCrate crate;

  /// Pays and saves the crate; resolves to what it paid, or null.
  final Future<RewardDelta?> Function() onOpen;

  /// Runs the opening for a paid crate.
  final Future<void> Function(RewardDelta paid) onOpened;
  final VoidCallback onClose;

  static String tierName(CrateTier tier) => switch (tier) {
    CrateTier.spark => 'SPARK CRATE',
    CrateTier.charge => 'CHARGE CRATE',
    CrateTier.surge => 'SURGE CRATE',
  };

  @override
  State<SigCrateSheet> createState() => _SigCrateSheetState();
}

class _SigCrateSheetState extends State<SigCrateSheet>
    with SingleTickerProviderStateMixin {
  late final AnimationController _idle = AnimationController(
    vsync: this,
    duration: SigMotion.spinIdle,
  );
  bool _opening = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !MediaQuery.disableAnimationsOf(context)) {
        unawaited(_idle.repeat());
      }
    });
  }

  @override
  void dispose() {
    _idle.dispose();
    super.dispose();
  }

  Future<void> _open() async {
    if (_opening) return;
    setState(() => _opening = true);
    final paid = await widget.onOpen();
    if (!mounted) return;
    if (paid == null) {
      setState(() => _opening = false);
      return;
    }
    await widget.onOpened(paid);
    if (mounted) widget.onClose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final crate = widget.crate;
    final layers = CrateLayers.of(crate.tier);
    final colour = SigEventIcons.tierColour(crate.tier, p);
    return SigSheetFrame(
      palette: p,
      children: [
        Text(
          SigCrateSheet.tierName(crate.tier),
          textAlign: TextAlign.center,
          style: SigType.headline.copyWith(color: p.text, fontSize: 26),
        ),
        Center(
          child: Semantics(
            image: true,
            label: 'Energy crate',
            child: AnimatedBuilder(
              animation: _idle,
              builder: (_, _) {
                final time =
                    _idle.value * SigMotion.spinIdle.inMilliseconds / 1000;
                return SizedBox(
                  height: 150 * (layers.closedHeight + 0.12),
                  child: OverflowBox(
                    alignment: Alignment.bottomCenter,
                    maxHeight: double.infinity,
                    child: SigCrateLayered(
                      layers: layers,
                      width: 150,
                      colour: colour,
                      hot: p.core,
                      seam: 0.25 + 0.2 * math.sin(time * 2 * math.pi / 2.8),
                      time: time,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'INSIDE',
          textAlign: TextAlign.center,
          style: SigType.label.copyWith(color: p.textMuted, fontSize: 12),
        ),
        const SizedBox(height: 6),
        for (final r in crate.contents)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Text(
              dailyRewardText(r),
              textAlign: TextAlign.center,
              style: SigType.label.copyWith(color: p.text, fontSize: 17),
            ),
          ),
        const SizedBox(height: 14),
        SigButton(
          palette: p,
          label: _opening ? 'OPENING…' : 'OPEN CRATE',
          onPressed: _opening ? null : _open,
          colour: p.success,
        ),
        const SizedBox(height: 8),
        SigButton.secondary(
          palette: p,
          label: 'LATER',
          onPressed: _opening ? null : widget.onClose,
        ),
      ],
    );
  }
}
