import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/levels/campaign_index.dart';
import 'package:snap_circuit/game/levels/campaign_segment.dart';
import 'package:snap_circuit/game/levels/level_codec.dart';
import 'package:snap_circuit/services/content/campaign_loader.dart';

/// Serves files from disk, or a fixed text for every key.
final class _Bundle extends CachingAssetBundle {
  _Bundle([this.text]);

  final String? text;

  @override
  Future<ByteData> load(String key) async {
    final bytes = utf8.encode(text ?? File(key).readAsStringSync());
    return ByteData.sublistView(Uint8List.fromList(bytes));
  }
}

void main() {
  test('loads the index and only the first segment at startup', () async {
    final campaign = await CampaignLoader(_Bundle()).load();
    final index = CampaignIndex.decode(
      jsonDecode(File(CampaignIndex.assetPath).readAsStringSync()),
    );
    expect(campaign.length, index.length);
    expect(campaign.levels, hasLength(100));
    expect(campaign.loadedSegments, {1});
    expect(CampaignLoader.assetPath, 'assets/levels/campaign_v1.json');
  });

  test('a broken file never reaches play', () async {
    await expectLater(
      CampaignLoader(_Bundle('{"schemaVersion": 1}')).load(),
      throwsA(isA<LevelFormatException>()),
    );
  });

  test('the default providers load the declared asset', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final campaign = await container.read(campaignProvider.future);
    expect(campaign.levels.first.id, 'c001');
  });

  test('the controller loads a segment on demand, once', () async {
    final bundle = _CountingBundle();
    final container = ProviderContainer(
      overrides: [
        campaignLoaderProvider.overrideWithValue(CampaignLoader(bundle)),
      ],
    );
    addTearDown(container.dispose);
    final base = await container.read(campaignProvider.future);
    expect(base.byNumber(150), isNull);
    final notifier = container.read(campaignProvider.notifier);
    final both = await Future.wait([
      notifier.ensure([150]),
      notifier.ensure([199, 120]),
    ]);
    expect(both.last.byNumber(150)?.id, 'c150');
    expect(container.read(campaignProvider).value?.byNumber(199)?.id, 'c199');
    expect(bundle.loads[CampaignSegment.assetPath(2)], 1);
    // Out-of-range levels are ignored.
    await notifier.ensure([0, 99999]);
  });
}

final class _CountingBundle extends _Bundle {
  final Map<String, int> loads = {};

  @override
  Future<ByteData> load(String key) {
    loads.update(key, (n) => n + 1, ifAbsent: () => 1);
    return super.load(key);
  }
}
