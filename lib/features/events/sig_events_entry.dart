import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/features/connectivity/require_online.dart';
import 'package:snap_circuit/features/daily/daily_providers.dart';
import 'package:snap_circuit/features/daily/sig_rail_button.dart';
import 'package:snap_circuit/features/events/event_providers.dart';
import 'package:snap_circuit/features/events/sig_crate_cinematic.dart';
import 'package:snap_circuit/features/events/sig_event_icons.dart';
import 'package:snap_circuit/features/events/sig_events_sheet.dart';
import 'package:snap_circuit/features/gameplay/player_controller.dart';
import 'package:snap_circuit/features/settings/feedback_provider.dart';
import 'package:snap_circuit/game/events/event_definition.dart';
import 'package:snap_circuit/game/progression/player_events.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/reward_delta.dart';
import 'package:snap_circuit/services/audio/sig_feedback.dart';
import 'package:snap_circuit/services/content/campaign_loader.dart';

/// The power events entry on Home (Phase 10, D-063), bound to the save.
/// Shown only while an event runs (or an ended one still holds crates);
/// a dot marks a crate ready to open. It never opens anything by itself.
class SigEventsEntry extends ConsumerStatefulWidget {
  const SigEventsEntry({required this.palette, super.key});

  final SignaturePalette palette;

  @override
  ConsumerState<SigEventsEntry> createState() => _SigEventsEntryState();
}

class _SigEventsEntryState extends ConsumerState<SigEventsEntry> {
  bool _busy = false;
  bool _tidied = false;

  int get _now => ref.read(clockProvider)();

  List<EventView> _views(PlayerState player) => player.eventViews(
    ref.read(eventConfigProvider),
    localDayAt(_now),
    levels: ref.read(campaignProvider).value?.length ?? 100,
  );

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final player = ref.watch(playerControllerProvider).value?.player;
    if (player == null) return const SizedBox.shrink();
    _tidyOnce(player);
    final views = _views(player);
    if (views.isEmpty) return const SizedBox.shrink();
    final ready = views.any((v) => v.claimable.isNotEmpty);
    final reactor = views
        .where((v) => v.template.metric == EventMetric.reactorCharge)
        .firstOrNull;
    final fill = reactor == null
        ? 0.6
        : reactor.value / reactor.template.finalTarget;
    return SigRailButton(
      palette: p,
      label: 'EVENTS',
      semantics: ready
          ? 'Power events, a crate is ready to open'
          : 'Power events, ${views.length} running',
      dot: ready,
      draw: (c) => SigEventIcons.reactor(c, p, fill: fill),
      onTap: () => unawaited(_openEvents()),
    );
  }

  /// Delivers crates of long-ended events once per visit (safe expiry).
  void _tidyOnce(PlayerState player) {
    if (_tidied) return;
    _tidied = true;
    final day = localDayAt(_now);
    if (!player.hasExpiredEvents(ref.read(eventConfigProvider), day)) return;
    scheduleMicrotask(() async {
      final before = player.wallet.balance;
      final outcome = await ref
          .read(playerControllerProvider.notifier)
          .command(
            (player, _, economy, now) => PlayerUpdated(
              player.settleExpiredEvents(
                ref.read(eventConfigProvider),
                economy,
                localDayAt(now),
                nowMs: now,
              ),
            ),
          );
      if (!mounted || outcome is! PlayerUpdated) return;
      final gained = outcome.state.wallet.balance - before;
      if (gained <= 0 && outcome.state.inventory == player.inventory) {
        return;
      }
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(
          content: Text('Crates from ended events were delivered to you.'),
        ),
      );
    });
  }

  Future<void> _openEvents() async {
    if (_busy) return;
    _busy = true;
    try {
      ref.read(feedbackProvider).play(SigSound.ui);
      final p = widget.palette;
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        barrierColor: p.scrim,
        builder: (sheet) => Consumer(
          builder: (context, ref, _) {
            final player = ref.watch(playerControllerProvider).value?.player;
            if (player == null) return const SizedBox.shrink();
            return SigEventsSheet(
              palette: p,
              views: _views(player),
              now: DateTime.fromMillisecondsSinceEpoch(_now),
              onCrate: (id, i) => unawaited(_openCrate(sheet, id, i)),
              onClose: () => Navigator.of(sheet).pop(),
            );
          },
        ),
      );
    } finally {
      _busy = false;
    }
  }

  Future<void> _openCrate(BuildContext sheet, String id, int index) async {
    final event = ref.read(eventConfigProvider).byId(id);
    if (event == null) return;
    final p = widget.palette;
    ref.read(feedbackProvider).play(SigSound.ui);
    await showModalBottomSheet<void>(
      context: sheet,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: p.scrim,
      builder: (crateSheet) => SigCrateSheet(
        palette: p,
        crate: event.template.milestones[index].crate,
        onOpen: () => _payCrate(id, index),
        onOpened: (paid) => showCrateCinematic(
          crateSheet,
          tier: event.template.milestones[index].crate.tier,
          title: SigCrateSheet.tierName(
            event.template.milestones[index].crate.tier,
          ),
          lines: paid.gains,
          feedback: ref.read(feedbackProvider),
        ),
        onClose: () => Navigator.of(crateSheet).pop(),
      ),
    );
  }

  /// Pays and saves the crate; resolves to what the save gained.
  Future<RewardDelta?> _payCrate(String id, int index) async {
    // Events need the internet like the rest of play (D-067).
    if (!await requireOnline(context, ref, leaveLabel: 'CLOSE')) return null;
    final before = ref.read(playerControllerProvider).value?.player;
    final outcome = await ref
        .read(playerControllerProvider.notifier)
        .command(
          (player, _, economy, now) => player.openCrate(
            ref.read(eventConfigProvider),
            economy,
            id,
            index,
            localDayAt(now),
            nowMs: now,
          ),
        );
    if (outcome case PlayerUpdated(:final state)) {
      return before == null
          ? RewardDelta()
          : RewardDelta.between(before, state);
    }
    ref.read(feedbackProvider).play(SigSound.invalid);
    return null;
  }
}
