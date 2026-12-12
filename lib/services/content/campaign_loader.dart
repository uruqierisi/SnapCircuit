import 'dart:isolate';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snap_circuit/game/levels/campaign.dart';

/// Loads and fully validates the bundled campaign off the UI isolate.
/// A broken file throws a `LevelFormatException` and never reaches play.
final class CampaignLoader {
  const CampaignLoader(this._bundle);

  static const String assetPath = 'assets/levels/campaign_v1.json';

  final AssetBundle _bundle;

  Future<Campaign> load() async {
    final text = await _bundle.loadString(assetPath);
    return Isolate.run(() => Campaign.parse(text));
  }
}

final campaignLoaderProvider = Provider<CampaignLoader>(
  (ref) => CampaignLoader(rootBundle),
);

/// The validated campaign (loaded once).
final campaignProvider = FutureProvider<Campaign>(
  (ref) => ref.watch(campaignLoaderProvider).load(),
);
