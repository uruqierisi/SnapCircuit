import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/features/daily/sig_daily_sheet.dart';
import 'package:snap_circuit/features/events/sig_crate_opening.dart';
import 'package:snap_circuit/features/events/sig_event_card.dart';
import 'package:snap_circuit/game/events/energy_crate.dart';
import 'package:snap_circuit/game/progression/player_events.dart';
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

/// One Energy Crate before and after opening: its exact contents are
/// listed up front. Only the first tap on OPEN counts.
class SigCrateSheet extends StatefulWidget {
  const SigCrateSheet({
    required this.palette,
    required this.crate,
    required this.onOpen,
    required this.onClose,
    this.onBurst,
    super.key,
  });

  final SignaturePalette palette;
  final EnergyCrate crate;

  /// Opens the crate; resolves to whether it was paid.
  final Future<bool> Function() onOpen;
  final VoidCallback onClose;

  /// Called once when the lid bursts open (sound and haptic cue).
  final VoidCallback? onBurst;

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
  late final AnimationController _pop = AnimationController(
    vsync: this,
    duration: SigMotion.crateOpen,
  );
  bool _opening = false;
  bool _opened = false;

  @override
  void dispose() {
    _pop.dispose();
    super.dispose();
  }

  Future<void> _open() async {
    if (_opening) return;
    setState(() => _opening = true);
    final paid = await widget.onOpen();
    if (!mounted) return;
    setState(() => _opened = paid);
    if (!paid) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _pop.value = 1;
      widget.onBurst?.call();
      return;
    }
    var burst = false;
    void cue() {
      if (burst || _pop.value < SigCrateOpening.burst) return;
      burst = true;
      widget.onBurst?.call();
    }

    _pop.addListener(cue);
    try {
      await _pop.forward(from: 0);
    } finally {
      _pop.removeListener(cue);
    }
    cue();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final crate = widget.crate;
    return SigSheetFrame(
      palette: p,
      children: [
        Text(
          SigCrateSheet.tierName(crate.tier),
          textAlign: TextAlign.center,
          style: SigType.headline.copyWith(color: p.text, fontSize: 26),
        ),
        const SizedBox(height: 8),
        Center(
          child: Semantics(
            image: true,
            label: _opened ? 'Opened energy crate' : 'Energy crate',
            child: AnimatedBuilder(
              animation: _pop,
              builder: (_, _) => SigCrateOpening(
                palette: p,
                tier: crate.tier,
                k: _opened ? _pop.value : 0,
                opened: _opened,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          _opened ? 'COLLECTED' : 'INSIDE',
          textAlign: TextAlign.center,
          style: SigType.label.copyWith(color: p.textMuted, fontSize: 12),
        ),
        const SizedBox(height: 6),
        for (final (i, r) in crate.contents.indexed)
          AnimatedBuilder(
            animation: _pop,
            builder: (_, child) {
              final k = _opened
                  ? SigCrateOpening.row(_pop.value, i, crate.contents.length)
                  : 1.0;
              return Opacity(
                opacity: _opened ? 0.25 + 0.75 * k : 1,
                child: Transform.translate(
                  offset: Offset(0, 14 * (1 - Curves.easeOutBack.transform(k))),
                  child: Transform.scale(
                    scale: 1 + 0.15 * math.sin(math.pi * k),
                    child: child,
                  ),
                ),
              );
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Text(
                dailyRewardText(r),
                textAlign: TextAlign.center,
                style: SigType.label.copyWith(
                  color: _opened ? p.success : p.text,
                  fontSize: 17,
                ),
              ),
            ),
          ),
        const SizedBox(height: 14),
        if (_opened)
          SigButton(palette: p, label: 'DONE', onPressed: widget.onClose)
        else ...[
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
            onPressed: widget.onClose,
          ),
        ],
      ],
    );
  }
}
