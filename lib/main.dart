import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:snap_circuit/app/app.dart';
import 'package:snap_circuit/app/composition.dart';
import 'package:snap_circuit/app/licenses.dart';
import 'package:snap_circuit/features/maintenance/maintenance_app.dart';
import 'package:snap_circuit/services/storage/save_store.dart';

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
  final overrides = productionOverrides(prefs: prefs, store: saveStore);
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
