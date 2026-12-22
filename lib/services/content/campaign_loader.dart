import 'dart:async';
import 'dart:convert';
import 'dart:isolate';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snap_circuit/features/gameplay/player_controller.dart';
import 'package:snap_circuit/game/levels/campaign.dart';
import 'package:snap_circuit/game/levels/campaign_index.dart';
import 'package:snap_circuit/game/levels/campaign_segment.dart';
import 'package:snap_circuit/game/levels/campaign_structure.dart';

/// Loads the bundled campaign lazily, off the UI isolate (Phase 16,
/// D-070): at startup only the index and segment 1 (the original 100
/// levels); other 100-level segments on demand. Every file is fully
/// validated; a broken one throws a `LevelFormatException` and never
/// reaches play.
final class CampaignLoader {
  const CampaignLoader(this._bundle, {this.isolate = true});

  /// Parse off the UI isolate (always in the app). Host widget tests turn
  /// it off: a spawned isolate never completes under the tester's fake
  /// clock (Phase 18F.1 §17).
  final bool isolate;

  Future<T> _parse<T>(T Function() parse) =>
      isolate ? Isolate.run(parse) : Future.value(parse());

  /// Segment 1: the original campaign v1 file, unchanged.
  static const String assetPath = 'assets/levels/campaign_v1.json';

  final AssetBundle _bundle;

  Future<Campaign> load() async {
    final text = await _bundle.loadString(assetPath);
    final index = CampaignIndex.decode(
      jsonDecode(await _bundle.loadString(CampaignIndex.assetPath)),
    );
    final base = await _parse(() => Campaign.parse(text));
    return base.withLength(index.length);
  }

  Future<CampaignSegment> loadSegment(int segment) async {
    final text = await _bundle.loadString(CampaignSegment.assetPath(segment));
    return _parse(() => CampaignSegment.parse(text, segment: segment));
  }
}

final campaignLoaderProvider = Provider<CampaignLoader>(
  (ref) => CampaignLoader(rootBundle),
);

/// The campaign as loaded at startup: index plus segment 1.
final campaignBaseProvider = FutureProvider<Campaign>(
  (ref) => ref.watch(campaignLoaderProvider).load(),
);

/// The campaign with the segments loaded so far. [CampaignController.ensure]
/// loads a level's segment before it is played or inspected.
final campaignProvider = AsyncNotifierProvider<CampaignController, Campaign>(
  CampaignController.new,
);

class CampaignController extends AsyncNotifier<Campaign> {
  final Map<int, Future<CampaignSegment>> _pending = {};

  @override
  Future<Campaign> build() => ref.watch(campaignBaseProvider.future);

  /// The campaign with the segments of [levels] in memory. Levels out of
  /// range are ignored. Concurrent calls share one load per segment.
  Future<Campaign> ensure(Iterable<int> levels) async {
    var campaign = await future;
    final missing = {
      for (final n in levels)
        if (n >= 1 && n <= campaign.length && !campaign.isLoaded(n))
          CampaignStructure.segmentOf(n),
    };
    for (final s in missing) {
      final loader = ref.read(campaignLoaderProvider);
      final segment = await (_pending[s] ??= loader.loadSegment(s));
      unawaited(_pending.remove(s));
      if (!ref.mounted) return campaign;
      campaign = (state.value ?? campaign).withSegment(
        segment,
        pinned: _pinned(),
      );
      state = AsyncData(campaign);
    }
    return campaign;
  }

  /// Segments the player needs kept: the active attempt's and the
  /// current level's.
  Set<int> _pinned() {
    final player = ref.read(playerControllerProvider).value?.player;
    if (player == null) return const {};
    final active = player.active?.levelId;
    final activeNumber = active == null
        ? null
        : CampaignStructure.numberOf(active);
    return {
      CampaignStructure.segmentOf(player.progress.unlockedLevel),
      if (activeNumber != null) CampaignStructure.segmentOf(activeNumber),
    };
  }
}
