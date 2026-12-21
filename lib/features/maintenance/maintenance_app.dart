import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:snap_circuit/app/theme/app_theme.dart';
import 'package:snap_circuit/features/maintenance/maintenance_screen.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/save/save_codec.dart';
import 'package:snap_circuit/services/content/campaign_loader.dart';
import 'package:snap_circuit/services/storage/campaign_reset_service.dart';
import 'package:snap_circuit/services/storage/save_repository.dart';
import 'package:snap_circuit/services/storage/save_store.dart';

/// True only in the temporary owner maintenance APK, built with
/// `--dart-define=SNAP_MAINTENANCE=true` (D-098). A compile-time constant,
/// so the normal release compiles the maintenance code out entirely.
const bool maintenanceRequested = bool.fromEnvironment('SNAP_MAINTENANCE');

/// Shows the maintenance screen before the game. The save is read here
/// with its own provider container; the game starts afterwards with a
/// fresh one, so it loads whatever maintenance left on disk.
void runMaintenance({
  required List<Override> overrides,
  required Directory directory,
  required SaveStore store,
  required void Function() startGame,
}) {
  final container = ProviderContainer(overrides: overrides);
  final service = CampaignResetService(
    directory: directory,
    store: store,
    config: EconomyConfig.standard,
    nowMs: () => DateTime.now().toUtc().millisecondsSinceEpoch,
    decode: (text) async {
      await container.read(campaignProvider.future);
      final campaign = await container
          .read(campaignProvider.notifier)
          .ensure(SaveRepository.referencedLevels(text));
      return SaveCodec.decodeText(text, campaign).state;
    },
  );
  runApp(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'SNAP CIRCUIT maintenance',
        theme: AppTheme.dark(),
        home: MaintenanceScreen(
          service: service,
          onOpenGame: () {
            startGame();
            SchedulerBinding.instance.addPostFrameCallback(
              (_) => container.dispose(),
            );
          },
        ),
      ),
    ),
  );
}
