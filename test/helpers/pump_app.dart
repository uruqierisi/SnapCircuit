import 'dart:convert';

import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/app.dart';
import 'package:snap_circuit/features/gameplay/player_controller.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/levels/campaign.dart';
import 'package:snap_circuit/services/content/campaign_loader.dart';
import 'package:snap_circuit/services/storage/save_repository.dart';
import 'package:snap_circuit/services/storage/settings_storage.dart';

import '../services/fake_save_store.dart';
import 'fake_settings_storage.dart';

Campaign? _campaign;

/// The bundled campaign, parsed once per test isolate.
Campaign bundledCampaign() => _campaign ??= Campaign.parse(
  File(CampaignLoader.assetPath).readAsStringSync(),
);

/// Test clock (UTC ms), adjustable per test.
int testNowMs = 1000000;

/// Provider overrides for an app with in-memory settings and save.
List<Override> appOverrides({
  required FakeSettingsStorage storage,
  FakeSaveStore? saves,
  Campaign? campaign,
  int Function()? clock,
}) => [
  settingsStorageProvider.overrideWithValue(storage),
  campaignBaseProvider.overrideWith(
    (ref) async => campaign ?? bundledCampaign(),
  ),
  saveRepositoryProvider.overrideWithValue(
    SaveRepository(
      saves ?? FakeSaveStore(),
      EconomyConfig.standard,
      () => testNowMs,
    ),
  ),
  clockProvider.overrideWithValue(clock ?? () => testNowMs),
];

/// Pumps the full app with in-memory settings and save and lets the
/// player load and Flame mount.
Future<void> pumpSnapCircuitApp(
  WidgetTester tester, {
  required FakeSettingsStorage storage,
  FakeSaveStore? saves,
  Campaign? campaign,
  List<Override> extra = const [],
  bool celebrateSeeded = false,
}) async {
  // A seeded save stands for a player who already saw its milestones
  // (the v7 migration does the same), unless a test asks otherwise.
  final seeded = saves?.primary;
  if (!celebrateSeeded && seeded != null) {
    final json = jsonDecode(seeded) as Map<String, Object?>;
    if (json['celebrated'] case final List<Object?> list when list.isEmpty) {
      saves!.primary = jsonEncode({...json, 'celebrated': null});
    }
  }
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...appOverrides(storage: storage, saves: saves, campaign: campaign),
        ...extra,
      ],
      child: const SnapCircuitApp(),
    ),
  );
  await pumpFrames(tester);
}

/// Advances time past theme animations and gesture-arena timers
/// (long-press 500 ms). Use instead of `pumpAndSettle`, which never settles
/// while a Flame game loop is running.
Future<void> pumpFrames(
  WidgetTester tester, {
  Duration total = const Duration(milliseconds: 600),
}) async {
  const frame = Duration(milliseconds: 50);
  for (var t = Duration.zero; t < total; t += frame) {
    await tester.pump(frame);
  }
}
