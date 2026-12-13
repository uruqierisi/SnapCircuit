import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/features/connectivity/connectivity_controller.dart';
import 'package:snap_circuit/features/connectivity/require_online.dart';
import 'package:snap_circuit/features/connectivity/sig_connection_overlay.dart';
import 'package:snap_circuit/services/connectivity/internet_reachability.dart';
import 'package:snap_circuit/services/storage/settings_storage.dart';

import '../../helpers/fake_settings_storage.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/real_fonts.dart';
import '../../helpers/sig_app.dart';

/// Reachability the test switches on and off.
final class _Network implements InternetReachability {
  bool up = true;
  int probes = 0;

  @override
  Future<bool> isReachable(Duration timeout) async {
    probes++;
    return up;
  }
}

/// Moves the app clock and fake time forward together.
Future<void> _advance(WidgetTester tester, Duration total) async {
  const step = Duration(milliseconds: 250);
  for (var t = Duration.zero; t < total; t += step) {
    testNowMs += step.inMilliseconds;
    await tester.pump(step);
  }
}

Finder get _overlay => find.byType(SigConnectionOverlay);

void main() {
  setUpAll(loadRealFonts);
  setUp(resetConnectionStartupCheck);

  testWidgets('offline at launch: the hub shows the overlay, and a level '
      'only starts once the player continues online', (tester) async {
    final net = _Network()..up = false;
    await bootToMenu(
      tester,
      saves: seededSaves(3),
      extra: [reachabilityProvider.overrideWithValue(net)],
    );
    expect(_overlay, findsOneWidget);
    expect(find.text('CONNECTION LOST'), findsOneWidget);
    expect(find.text('Internet connection required.'), findsOneWidget);
    await tester.tap(find.text('CLOSE'));
    await _advance(tester, const Duration(seconds: 1));
    expect(_overlay, findsNothing);

    await tester.tap(find.textContaining('PLAY  ·  LEVEL'));
    await _advance(tester, const Duration(seconds: 1));
    expect(_overlay, findsOneWidget);
    expect(player(tester).active, isNull, reason: 'nothing starts offline');

    net.up = true;
    await tester.tap(find.text('RECONNECT'));
    await _advance(tester, const Duration(milliseconds: 500));
    expect(find.text('CONNECTED'), findsOneWidget);
    await tester.tap(find.text('CONTINUE'));
    await _advance(tester, const Duration(seconds: 1));
    expect(_overlay, findsNothing);
    expect(player(tester).active?.levelId, 'c003');
  });

  testWidgets('losing the connection mid-level pauses play after the grace '
      'period, keeps the attempt, and resumes it online', (tester) async {
    final net = _Network();
    await bootToGame(
      tester,
      saves: seededSaves(3),
      extra: [reachabilityProvider.overrideWithValue(net)],
    );
    final session = active(tester);
    await tapCell(tester, spinnable(session));
    await _advance(tester, const Duration(milliseconds: 500));
    final moves = active(tester).movesUsed;
    final lives = player(tester).lives;
    final coins = player(tester).wallet.balance;
    expect(moves, 1);

    net.up = false;
    // The next periodic check (15 s) fails: still inside the grace.
    await _advance(tester, const Duration(seconds: 15));
    expect(_overlay, findsNothing);
    await _advance(tester, const Duration(seconds: 6));
    expect(_overlay, findsOneWidget);

    // Touches never reach the board, and nothing was lost.
    await tester.tapAt(const Offset(206, 500));
    await _advance(tester, const Duration(milliseconds: 500));
    expect(active(tester).movesUsed, moves);
    expect(active(tester).attemptId, session.attemptId);
    expect(player(tester).lives, lives);
    expect(player(tester).wallet.balance, coins);

    // Back online: detected automatically, then the player continues.
    net.up = true;
    await _advance(tester, const Duration(seconds: 16));
    expect(find.text('CONNECTED'), findsOneWidget);
    await tester.tap(find.text('CONTINUE'));
    await _advance(tester, const Duration(seconds: 1));
    expect(_overlay, findsNothing);
    await tapCell(tester, spinnable(active(tester)));
    await _advance(tester, const Duration(milliseconds: 500));
    expect(active(tester).movesUsed, moves + 1);
  });

  testWidgets('HOME from the overlay keeps the saved attempt and costs '
      'nothing', (tester) async {
    final net = _Network();
    await bootToGame(
      tester,
      saves: seededSaves(3),
      extra: [reachabilityProvider.overrideWithValue(net)],
    );
    await tapCell(tester, spinnable(active(tester)));
    await _advance(tester, const Duration(milliseconds: 500));
    final before = player(tester);
    net.up = false;
    await _advance(tester, const Duration(seconds: 22));
    expect(_overlay, findsOneWidget);
    await tester.tap(find.text('HOME'));
    await _advance(tester, const Duration(seconds: 1));
    expect(_overlay, findsNothing);
    expect(find.textContaining('PLAY  ·  LEVEL'), findsOneWidget);
    final after = player(tester);
    expect(after.active?.attemptId, before.active?.attemptId);
    expect(after.active?.movesUsed, before.active?.movesUsed);
    expect(after.lives, before.lives);
    expect(after.wallet.balance, before.wallet.balance);
  });

  testWidgets('the overlay is never stacked', (tester) async {
    final net = _Network()..up = false;
    late BuildContext ctx;
    late WidgetRef widgetRef;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          reachabilityProvider.overrideWithValue(net),
          settingsStorageProvider.overrideWithValue(FakeSettingsStorage()),
        ],
        child: MaterialApp(
          home: Consumer(
            builder: (context, ref, _) {
              ctx = context;
              widgetRef = ref;
              return const SizedBox.expand();
            },
          ),
        ),
      ),
    );
    final first = showConnectionOverlay(ctx, widgetRef, leaveLabel: 'CLOSE');
    await tester.pump(const Duration(milliseconds: 400));
    expect(
      await showConnectionOverlay(ctx, widgetRef, leaveLabel: 'CLOSE'),
      isFalse,
    );
    await tester.pump();
    expect(_overlay, findsOneWidget);
    // Its own Material: no fallback (underlined) text styles in a dialog.
    expect(
      find.descendant(of: _overlay, matching: find.byType(Material)),
      findsOneWidget,
    );
    await tester.tap(find.text('CLOSE'));
    await _advance(tester, const Duration(seconds: 1));
    expect(await first, isFalse);
  });

  for (final dark in [false, true]) {
    for (final size in const [Size(320, 640), Size(412, 915)]) {
      testWidgets('the overlay fits ${size.width.toInt()} wide, '
          '${dark ? 'dark' : 'light'}, with reduced motion', (tester) async {
        await tester.binding.setSurfaceSize(size);
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final p = SignaturePalette.forBrightness(
          dark ? Brightness.dark : Brightness.light,
        );
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              reachabilityProvider.overrideWithValue(_Network()..up = false),
            ],
            child: MaterialApp(
              home: SigConnectionOverlay(
                palette: p,
                still: true,
                leaveLabel: 'HOME',
                onExit: (_) {},
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 100));
        expect(tester.takeException(), isNull);
        expect(find.text('RECONNECT'), findsOneWidget);
        expect(
          find.text('NO INTERNET · RETRYING AUTOMATICALLY'),
          findsOneWidget,
        );
        await tester.pumpWidget(const SizedBox());
      });
    }
  }
}
