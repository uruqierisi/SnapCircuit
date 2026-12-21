import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/game/feel/signature_moment.dart';
import 'package:snap_circuit/game/levels/level_prestige.dart';
import 'package:snap_circuit/shared/signature/sig_mascot.dart';
import 'package:snap_circuit/shared/signature/sig_mascot_emote.dart';
import 'package:snap_circuit/shared/signature/sig_victory_moment.dart';
import 'package:snap_circuit/shared/signature/sig_victory_ohmi.dart';

void main() {
  const p = SignaturePalette.darkMode;

  test('only PERFECT, CLUTCH and OVERCHARGED restyle the victory', () {
    expect(
      victoryVariant(const MomentPick(SignatureMoment.perfect, []), p)?.accent,
      p.gold,
    );
    expect(
      victoryVariant(const MomentPick(SignatureMoment.clutch, []), p)?.emote,
      MascotEmote.surprised,
    );
    expect(
      victoryVariant(
        const MomentPick(SignatureMoment.overcharged, []),
        p,
      )?.accent,
      p.materials[2],
    );
    for (final m in [
      SignatureMoment.powerSurge,
      SignatureMoment.brilliant,
      SignatureMoment.onFire,
      SignatureMoment.cleanCircuit,
    ]) {
      expect(victoryVariant(MomentPick(m, const []), p), isNull, reason: '$m');
    }
    expect(victoryVariant(null, p), isNull);
    expect(victoryVariant(MomentPick.none, p), isNull);
    // A Living World milestone is the headline only when nothing else is.
    expect(
      victoryVariant(MomentPick.none, p, milestone: true)?.accent,
      p.accent,
    );
    expect(
      victoryVariant(
        const MomentPick(SignatureMoment.perfect, []),
        p,
        milestone: true,
      )?.accent,
      p.gold,
    );
  });

  testWidgets('Ohmi takes the variant emote and stays within its travel', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: SigVictoryOhmi(
            prestige: LevelPrestige.normal,
            variant: victoryVariant(
              const MomentPick(SignatureMoment.perfect, []),
              p,
            ),
            time: 0.36,
            still: false,
            arrive: 1,
          ),
        ),
      ),
    );
    final ohmi = tester.widget<SigMascot>(find.byType(SigMascot));
    expect(ohmi.emote, MascotEmote.starstruck);
    final hop = tester.widget<Transform>(find.byType(Transform).first);
    final dy = hop.transform.getTranslation().y;
    expect(-dy, lessThanOrEqualTo(124 * 0.08 + 1e-6));
    expect(-dy, greaterThan(0));
  });
}
