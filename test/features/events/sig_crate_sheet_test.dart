import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/features/events/sig_events_sheet.dart';
import 'package:snap_circuit/game/economy/daily_reward.dart';
import 'package:snap_circuit/game/events/energy_crate.dart';

/// Phase 17.4/17.10: the crate's sound and haptic land with the lid
/// burst, exactly once; a refused crate never bursts.
void main() {
  final p = SignaturePalette.forBrightness(Brightness.dark);
  const crate = EnergyCrate(CrateTier.charge, [DailyCoins(40)]);

  Future<int> open(
    WidgetTester tester, {
    required bool paid,
    bool still = false,
  }) async {
    var bursts = 0;
    await tester.binding.setSurfaceSize(const Size(412, 915));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(
            size: const Size(412, 915),
            disableAnimations: still,
          ),
          child: Scaffold(
            body: SingleChildScrollView(
              child: SigCrateSheet(
                palette: p,
                crate: crate,
                onOpen: () async => paid,
                onBurst: () => bursts++,
                onClose: () {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('OPEN CRATE'));
    await tester.pump();
    expect(bursts, still && paid ? 1 : 0);
    for (var i = 0; i < 90; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    await tester.pump(SigMotion.crateOpen);
    return bursts;
  }

  testWidgets('a paid crate bursts once, mid-animation', (tester) async {
    expect(await open(tester, paid: true), 1);
    expect(find.text('DONE'), findsOneWidget);
  });

  testWidgets('reduced motion bursts at once', (tester) async {
    expect(await open(tester, paid: true, still: true), 1);
  });

  testWidgets('a refused crate never bursts', (tester) async {
    expect(await open(tester, paid: false), 0);
    expect(find.text('DONE'), findsNothing);
  });
}
