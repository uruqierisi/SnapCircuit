import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/theme/app_theme.dart';
import 'package:snap_circuit/features/maintenance/maintenance_screen.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/save/save_codec.dart';
import 'package:snap_circuit/services/storage/campaign_reset_service.dart';
import 'package:snap_circuit/services/storage/save_store.dart';

import '../../game/progression/reset_fixtures.dart';

void main() {
  late Directory dir;
  late FileSaveStore files;
  late String original;
  late int opened;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('maintenance_');
    files = FileSaveStore(dir);
    original = ownerSaveText();
    await files.write(original);
    opened = 0;
  });

  tearDown(() => dir.delete(recursive: true));

  /// Lets real file work finish, then draws the result.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 300; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
      if (i > 2 && find.byType(LinearProgressIndicator).evaluate().isEmpty) {
        return;
      }
    }
    fail('maintenance work did not finish');
  }

  Future<void> open(WidgetTester tester, {Size size = const Size(360, 740)}) {
    tester.view.physicalSize = size * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final service = CampaignResetService(
      directory: dir,
      store: files,
      decode: (text) async => SaveCodec.decodeText(text, longCampaign()).state,
      config: EconomyConfig.standard,
      nowMs: () => 1797800001000,
    );
    return tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: MaintenanceScreen(service: service, onOpenGame: () => opened++),
      ),
    );
  }

  /// Scrolls the lazily built list until [label] is on screen.
  Future<void> reveal(WidgetTester tester, String label) async {
    await tester.scrollUntilVisible(
      find.text(label),
      120,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text(label));
    await tester.pump();
  }

  Future<void> tapAndAnswer(
    WidgetTester tester,
    String button,
    String answer,
  ) async {
    await reveal(tester, button);
    await tester.tap(find.text(button));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text(answer),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    await settle(tester);
  }

  Future<bool> enabled(WidgetTester tester, String label) async {
    await reveal(tester, label);
    final button = tester.widget<ButtonStyleButton>(
      find.ancestor(
        of: find.text(label),
        matching: find.bySubtype<ButtonStyleButton>(),
      ),
    );
    return button.onPressed != null;
  }

  testWidgets('shows the real save and the three buttons', (tester) async {
    await open(tester);
    await settle(tester);
    expect(find.text('347'), findsOneWidget);
    expect(find.text('12345'), findsOneWidget);
    expect(find.text('Hammer'), findsOneWidget);
    expect(find.text('Free Turn'), findsOneWidget);
    expect(await enabled(tester, MaintenanceScreen.resetLabel), isTrue);
    expect(await enabled(tester, MaintenanceScreen.restoreLabel), isFalse);
    expect(await enabled(tester, MaintenanceScreen.cancelLabel), isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('answering CANCEL in the dialog changes nothing', (tester) async {
    await open(tester);
    await settle(tester);
    await tapAndAnswer(tester, MaintenanceScreen.resetLabel, 'CANCEL');
    expect(await tester.runAsync(files.readPrimary), original);
    expect(find.text('347'), findsOneWidget);
  });

  testWidgets('reset, before/after summary, then restore', (tester) async {
    await open(tester, size: const Size(320, 568));
    await settle(tester);
    await tapAndAnswer(tester, MaintenanceScreen.resetLabel, 'RESET');

    expect(find.text('BEFORE'), findsOneWidget);
    expect(find.text('AFTER'), findsOneWidget);
    // Coins, five boosters and lives.
    expect(find.text('unchanged', skipOffstage: false), findsNWidgets(7));
    expect(find.text('CHANGED', skipOffstage: false), findsNothing);
    expect(
      find.text(MaintenanceScreen.resetLabel, skipOffstage: false),
      findsNothing,
    );
    expect(await enabled(tester, MaintenanceScreen.restoreLabel), isTrue);
    await reveal(tester, MaintenanceScreen.openLabel);
    expect(find.text(MaintenanceScreen.openLabel), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tapAndAnswer(tester, MaintenanceScreen.restoreLabel, 'RESTORE');
    expect(await tester.runAsync(files.readPrimary), original);
    expect(
      find.text('Original save restored', skipOffstage: false),
      findsOneWidget,
    );
  });

  testWidgets('confirming hides restore; open game leaves', (tester) async {
    await open(tester);
    await settle(tester);
    await tapAndAnswer(tester, MaintenanceScreen.resetLabel, 'RESET');
    await tapAndAnswer(tester, MaintenanceScreen.confirmLabel, 'KEEP');
    expect(find.text('Reset kept', skipOffstage: false), findsOneWidget);
    expect(await enabled(tester, MaintenanceScreen.restoreLabel), isFalse);
    expect(
      find.text(MaintenanceScreen.resetLabel, skipOffstage: false),
      findsNothing,
    );
    await reveal(tester, MaintenanceScreen.openLabel);
    await tester.tap(find.text(MaintenanceScreen.openLabel));
    expect(opened, 1);
  });
}
