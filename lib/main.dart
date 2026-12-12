import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:snap_circuit/app/app.dart';
import 'package:snap_circuit/app/licenses.dart';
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

  runApp(
    ProviderScope(
      overrides: [
        settingsStorageProvider.overrideWithValue(
          SharedPreferencesSettingsStorage(prefs),
        ),
      ],
      child: const SnapCircuitApp(),
    ),
  );
}
