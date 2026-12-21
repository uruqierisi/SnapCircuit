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
import 'package:snap_circuit/features/analytics/analytics_providers.dart';
import 'package:snap_circuit/features/connectivity/connectivity_controller.dart';
import 'package:snap_circuit/features/gameplay/player_controller.dart';
import 'package:snap_circuit/features/maintenance/maintenance_app.dart';
import 'package:snap_circuit/features/purchases/purchase_providers.dart';
import 'package:snap_circuit/features/purchases/sig_dev_purchase_sheet.dart';
import 'package:snap_circuit/features/settings/feedback_provider.dart';
import 'package:snap_circuit/game/analytics/analytics_event.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/purchases/purchase_catalog.dart';
import 'package:snap_circuit/services/analytics/analytics_sink.dart';
import 'package:snap_circuit/services/audio/music_player.dart';
import 'package:snap_circuit/services/audio/sig_feedback.dart';
import 'package:snap_circuit/services/connectivity/http_reachability.dart';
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
  final saveStore = FileSaveStore(supportDir);
  final saves = SaveRepository(
    saveStore,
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

  // In-app purchases (Phase 12, D-066): no store and no verifier in
  // release; the test store only in a debug build with SNAP_DEV_IAP=true.
  final purchases = purchasesFor(
    release: kReleaseMode,
    devStore: devPurchasesRequested,
    present: presentDevPurchase,
    catalog: PurchaseCatalog.standard,
    now: () => DateTime.now().toUtc().millisecondsSinceEpoch,
  );

  // Analytics (Phase 13, D-069): bounded in-memory diagnostics in debug
  // builds, nothing at all in release. No external telemetry.
  final AnalyticsSink analytics = kReleaseMode
      ? const NoAnalytics()
      : LocalDiagnostics(
          now: () => DateTime.now().toUtc().millisecondsSinceEpoch,
        );
  final previousOnError = FlutterError.onError;
  FlutterError.onError = (details) {
    analytics.record(AnalyticsEvent('app_error', const {'kind': 'flutter'}));
    previousOnError?.call(details);
  };

  final feedback = SigFeedbackLive();
  // Loads the 17 original SFX in the background while the splash shows.
  unawaited(feedback.warmUp());

  final overrides = [
    settingsStorageProvider.overrideWithValue(
      SharedPreferencesSettingsStorage(prefs),
    ),
    saveRepositoryProvider.overrideWithValue(saves),
    // One preloaded voice per sound for the app's lifetime (D-056).
    feedbackOutputProvider.overrideWithValue(feedback),
    // Optional original music (Phase 18.8), loaded on first play.
    musicPlayerProvider.overrideWithValue(LayeredMusic()),
    adServiceProvider.overrideWithValue(ads),
    // Internet is required to play (owner decision, D-067).
    reachabilityProvider.overrideWithValue(HttpReachability()),
    purchaseServiceProvider.overrideWithValue(purchases.service),
    purchaseVerifierProvider.overrideWithValue(purchases.verifier),
    acceptSandboxProvider.overrideWithValue(purchases.acceptSandbox),
    analyticsProvider.overrideWithValue(analytics),
  ];
  void startGame() => runApp(
    ProviderScope(overrides: overrides, child: const SnapCircuitApp()),
  );
  // Temporary owner maintenance APK only (D-098): compiled out otherwise.
  if (maintenanceRequested) {
    runMaintenance(
      overrides: overrides,
      directory: supportDir,
      store: saveStore,
      startGame: startGame,
    );
  } else {
    startGame();
  }
}
