import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:snap_circuit/app/app.dart';
import 'package:snap_circuit/app/licenses.dart';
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

  runApp(
    ProviderScope(
      overrides: [
        settingsStorageProvider.overrideWithValue(
          SharedPreferencesSettingsStorage(prefs),
        ),
        saveRepositoryProvider.overrideWithValue(saves),
        // One player per sound for the app's lifetime (17 original SFX).
        feedbackOutputProvider.overrideWithValue(SigFeedbackLive()),
      ],
      child: const SnapCircuitApp(),
    ),
  );
}
