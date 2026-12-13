import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:snap_circuit/app/app.dart';
import 'package:snap_circuit/app/licenses.dart';
import 'package:snap_circuit/features/ads/ad_providers.dart';
import 'package:snap_circuit/features/ads/sig_dev_ad_sheet.dart';
import 'package:snap_circuit/features/gameplay/player_controller.dart';
import 'package:snap_circuit/features/settings/feedback_provider.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/services/audio/sig_feedback.dart';
import 'package:snap_circuit/services/storage/save_repository.dart';
import 'package:snap_circuit/services/storage/save_store.dart';
import 'package:snap_circuit/services/storage/settings_storage.dart';

/// Composition root: platform setup + dependency wiring, then the app.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  BundledLicenses.register();

  // SNAP CIRCUIT is a portrait-only game (also enforced natively on
  // Android/iOS; this call covers platforms without manifest config).
  await SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.portraitUp,
  ]);

  final prefs = await SharedPreferences.getInstance();
  // Progress lives in one atomic JSON file in app support storage (D-041).
  final supportDir = await getApplicationSupportDirectory();
  final saves = SaveRepository(
    FileSaveStore(supportDir),
    EconomyConfig.standard,
    () => DateTime.now().toUtc().millisecondsSinceEpoch,
  );

  // Ads (Phase 11, D-064): no provider in release; the development
  // fake only in a debug build started with SNAP_DEV_ADS=true.
  final ads = adServiceFor(
    release: kReleaseMode,
    devAds: devAdsRequested,
    present: presentDevAd,
  );
  unawaited(ads.initialize());

  final feedback = SigFeedbackLive();
  // Loads the 17 original SFX in the background while the splash shows.
  unawaited(feedback.warmUp());

  runApp(
    ProviderScope(
      overrides: [
        settingsStorageProvider.overrideWithValue(
          SharedPreferencesSettingsStorage(prefs),
        ),
        saveRepositoryProvider.overrideWithValue(saves),
        // One preloaded voice per sound for the app's lifetime (D-056).
        feedbackOutputProvider.overrideWithValue(feedback),
        adServiceProvider.overrideWithValue(ads),
      ],
      child: const SnapCircuitApp(),
    ),
  );
}
