import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/shared/signature/sig_reward_flight.dart';

/// Phase 17.4: rewards travel and counters roll, but the real balance is
/// spoken at once and reduced motion skips straight to the end.
void main() {
  final p = SignaturePalette.forBrightness(Brightness.light);

  Widget host(int amount, {bool still = false}) => MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: still),
      child: Scaffold(
        body: Center(
          child: SigRollingCoins(palette: p, amount: amount),
        ),
      ),
    ),
  );

  testWidgets('the counter rolls up to the new balance', (tester) async {
    await tester.pumpWidget(host(100));
    expect(find.text('100'), findsOneWidget);
    await tester.pumpWidget(host(150));
    expect(find.bySemanticsLabel('150 coins'), findsOneWidget);
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    final mid = int.parse(tester.widget<Text>(find.byType(Text)).data ?? '0');
    expect(mid, inExclusiveRange(100, 150));
    await tester.pump(SigMotion.coinRoll);
    expect(find.text('150'), findsOneWidget);
  });

  testWidgets('reduced motion shows the new balance at once', (tester) async {
    await tester.pumpWidget(host(100, still: true));
    await tester.pumpWidget(host(260, still: true));
    await tester.pump();
    expect(find.text('260'), findsOneWidget);
  });
}
