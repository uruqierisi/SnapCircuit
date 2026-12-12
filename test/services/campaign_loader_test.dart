import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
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
  test('loads and validates the bundled campaign', () async {
    final campaign = await CampaignLoader(_Bundle()).load();
    expect(campaign.levels, hasLength(100));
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
}
