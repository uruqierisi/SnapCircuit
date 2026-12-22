import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:snap_circuit/game/levels/campaign.dart';
import 'package:snap_circuit/services/content/campaign_loader.dart';

/// The campaign's asset files read straight from disk, synchronously, so
/// the production [CampaignLoader] works under the widget tester's fake
/// clock (Phase 18F.1 §17: host tests of levels past 100 used to fall
/// back to level 100 because only the v1 file was parsed).
final class DiskAssetBundle extends AssetBundle {
  @override
  Future<ByteData> load(String key) =>
      SynchronousFuture(ByteData.sublistView(File(key).readAsBytesSync()));

  @override
  Future<String> loadString(String key, {bool cache = true}) =>
      SynchronousFuture(utf8.decode(File(key).readAsBytesSync()));

  @override
  Future<T> loadStructuredData<T>(
    String key,
    Future<T> Function(String value) parser,
  ) async => parser(await loadString(key));
}

Campaign? _base;

/// The full campaign as the app loads it at start (index plus segment 1),
/// with later segments loaded on demand from disk.
Future<Campaign> fullCampaignBase() async =>
    _base ??= await CampaignLoader(DiskAssetBundle(), isolate: false).load();

/// Overrides that make the app load segments from disk.
List<Override> fullCampaignOverrides() => [
  campaignLoaderProvider.overrideWithValue(
    CampaignLoader(DiskAssetBundle(), isolate: false),
  ),
];
