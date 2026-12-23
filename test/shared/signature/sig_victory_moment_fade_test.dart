import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/game/feel/signature_moment.dart';
import 'package:snap_circuit/game/progression/overcharge_state.dart';
import 'package:snap_circuit/shared/signature/sig_overcharge_meter.dart';
import 'package:snap_circuit/shared/signature/sig_victory_moment.dart';

/// Phase 18F.1 review pass 2: the OVERCHARGE meter row must not show at
/// full strength before the board has lifted out of its way; it fades in
/// with the headline.
void main() {
  Widget moment(double t) => MaterialApp(
    home: Scaffold(
      body: Center(
        child: SigVictoryMoment(
          palette: SignaturePalette.darkMode,
          t: t,
          pick: const MomentPick(SignatureMoment.perfect, []),
          streak: const OverchargeState(streak: 2, best: 2),
          before: 1,
        ),
      ),
    ),
  );

  double meterOpacity(WidgetTester tester) => tester
      .widget<Opacity>(
        find
            .ancestor(
              of: find.byType(SigOverchargeMeter),
              matching: find.byType(Opacity),
            )
            .first,
      )
      .opacity;

  testWidgets('the meter row is hidden while the win is still landing', (
    tester,
  ) async {
    await tester.pumpWidget(moment(0));
    expect(meterOpacity(tester), 0);
  });

  testWidgets('the meter row is fully shown once the headline has landed', (
    tester,
  ) async {
    await tester.pumpWidget(moment(1));
    expect(meterOpacity(tester), 1);
  });
}
