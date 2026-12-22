import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:snap_circuit/app/app.dart';
import 'package:snap_circuit/app/composition.dart';
import 'package:snap_circuit/app/theme/app_theme.dart';
import 'package:snap_circuit/app/theme/tokens/dimensions.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/qa/qa_presets.dart';
import 'package:snap_circuit/services/content/campaign_loader.dart';
import 'package:snap_circuit/services/storage/save_repository.dart';
import 'package:snap_circuit/services/storage/save_store.dart';

/// Entry point of the internal QA build (Phase 18F, brief §24):
/// `flutter build apk --profile -P snapTestId=true -t lib/qa/qa_main.dart
/// --dart-define=SNAP_DEV_ADS=true`. It installs beside the real app as
/// `com.elevateurbox.snapcircuit.test` ("SNAP CIRCUIT TEST"), picks a
/// seeded save, then runs the real game over it with a QA banner. The
/// shipped app's entry point (`lib/main.dart`) never imports this file.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.portraitUp,
  ]);
  final prefs = await SharedPreferences.getInstance();
  final support = await getApplicationSupportDirectory();
  final dir = Directory('${support.path}/qa_profile')
    ..createSync(recursive: true);
  final store = FileSaveStore(dir);
  final overrides = productionOverrides(prefs: prefs, store: store);
  void startGame() => runApp(
    ProviderScope(
      overrides: overrides,
      child: const _QaBanner(child: SnapCircuitApp()),
    ),
  );
  Future<void> choose(QaPreset? preset) async {
    if (preset != null) {
      final saves = SaveRepository(
        store,
        EconomyConfig.standard,
        () => DateTime.now().toUtc().millisecondsSinceEpoch,
      );
      final campaign = await CampaignLoader(rootBundle).load();
      await saves.save(
        QaPreset.presented(
          preset.build(DateTime.now().toUtc().millisecondsSinceEpoch),
          campaign,
        ),
      );
    }
    startGame();
  }

  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark(),
      home: QaLauncher(
        hasSave: File('${dir.path}/save.json').existsSync(),
        onChoose: choose,
      ),
    ),
  );
}

/// The preset list. Continue keeps the QA save as it was left.
class QaLauncher extends StatelessWidget {
  const QaLauncher({required this.hasSave, required this.onChoose, super.key});

  final bool hasSave;

  /// Null continues with the existing QA save.
  final Future<void> Function(QaPreset? preset) onChoose;

  @override
  Widget build(BuildContext context) {
    final groups = <String, List<QaPreset>>{};
    for (final p in QaPreset.all) {
      (groups[p.group] ??= []).add(p);
    }
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('SNAP CIRCUIT · QA build')),
      body: ListView(
        padding: const EdgeInsets.all(Space.md),
        children: [
          Text(
            'Internal QA only. Choosing a preset replaces the QA save '
            '(never the real app). Simulated ads stand in for POWER '
            'CHARGE. Theme: Settings in the game.',
            style: text.bodySmall,
          ),
          if (hasSave)
            ListTile(
              title: const Text('Continue the current QA save'),
              onTap: () => onChoose(null),
            ),
          for (final entry in groups.entries) ...[
            Padding(
              padding: const EdgeInsets.only(top: Space.md),
              child: Text(entry.key, style: text.titleMedium),
            ),
            for (final p in entry.value)
              ListTile(
                dense: true,
                title: Text(p.title),
                onTap: () => onChoose(p),
              ),
          ],
        ],
      ),
    );
  }
}

/// Marks every screen of the QA build.
class _QaBanner extends StatelessWidget {
  const _QaBanner({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.ltr,
    child: Banner(message: 'QA', location: BannerLocation.topEnd, child: child),
  );
}
