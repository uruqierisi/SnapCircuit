import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/features/journey/journey_providers.dart';
import 'package:snap_circuit/features/journey/sig_journey_screen.dart';
import 'package:snap_circuit/features/rewards/sig_reward_reveal.dart';
import 'package:snap_circuit/features/spin/sig_spin_generator.dart';
import 'package:snap_circuit/game/levels/campaign_structure.dart';
import 'package:snap_circuit/shared/signature/sig_reward_flight.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/real_fonts.dart';
import '../../helpers/sig_app.dart';

/// Always draws [value] (the first coin section for 0).
final class _Fixed implements math.Random {
  _Fixed(this.value);
  final int value;
  int draws = 0;
  @override
  int nextInt(int max) {
    draws++;
    return value;
  }

  @override
  double nextDouble() => 0;
  @override
  bool nextBool() => false;
}

Map<String, int> _completed(int levels) => {
  for (var l = 1; l <= levels; l++) CampaignStructure.levelId(l): 3,
};

Future<void> _settle(WidgetTester tester, [int ms = 1000]) =>
    pumpFrames(tester, total: Duration(milliseconds: ms));

void main() {
  setUpAll(loadRealFonts);

  testWidgets('Journey Rewards claims reached nodes once and saves them', (
    tester,
  ) async {
    final saves = seededSaves(31, bestStars: _completed(30));
    await bootToMenu(tester, saves: saves);
    final card = find.bySemanticsLabel(RegExp(r'^Journey rewards\. 3 rewards'));
    expect(card, findsOneWidget);
    await tester.tap(card);
    await _settle(tester);
    expect(find.byType(SigJourneyScreen), findsOneWidget);
    await tester.tap(find.text('CLAIM ALL  ·  3 REWARDS'));
    await _settle(tester, 1500);
    expect(player(tester).wallet.balance, 230);
    expect(player(tester).rewards.journey.through, 30);
    final saved = jsonDecode(saves.primary!) as Map<String, Object?>;
    final journey = (saved['rewards']! as Map)['journey'] as Map;
    expect(journey['through'], 30);
    expect(find.text('CLAIM ALL  ·  3 REWARDS'), findsNothing);
    expect(find.text('CLAIM'), findsNothing, reason: 'nothing left to claim');
  });

  testWidgets('Claim All shows one exact consolidated reveal', (tester) async {
    final saves = seededSaves(101, bestStars: _completed(100));
    await bootToMenu(tester, saves: saves);
    await tester.tap(
      find.bySemanticsLabel(RegExp(r'^Journey rewards\. 10 rewards')),
    );
    await _settle(tester);
    final before = player(tester);
    await tester.tap(find.text('CLAIM ALL  ·  10 REWARDS'));
    await _settle(tester, 2500);
    final after = player(tester);
    expect(after.rewards.journey.through, 100);
    expect(find.text('10 REWARDS CLAIMED'), findsOneWidget);
    final gained = after.wallet.balance - before.wallet.balance;
    expect(gained, greaterThan(0));
    expect(find.text('+$gained'), findsOneWidget, reason: 'exact total');
    await tester.tap(find.text('COLLECT'));
    await _settle(tester, 1500);
    expect(find.byType(SigRewardReveal), findsNothing);
    expect(after.wallet.balance, player(tester).wallet.balance, reason: 'once');
  });

  testWidgets('the Journey counter waits for the collected coins', (
    tester,
  ) async {
    final saves = seededSaves(101, bestStars: _completed(100));
    await bootToMenu(tester, saves: saves);
    await tester.tap(
      find.bySemanticsLabel(RegExp(r'^Journey rewards\. 10 rewards')),
    );
    await _settle(tester);
    int shown() => tester
        .widget<SigRollingCoins>(
          find.descendant(
            of: find.byType(SigJourneyScreen),
            matching: find.byType(SigRollingCoins),
          ),
        )
        .amount;
    final before = player(tester).wallet.balance;
    expect(shown(), before);
    await tester.tap(find.text('CLAIM ALL  ·  10 REWARDS'));
    await _settle(tester, 2500);
    final after = player(tester).wallet.balance;
    expect(after, greaterThan(before), reason: 'saved at once');
    expect(shown(), before, reason: 'the reveal has not been collected');
    await tester.tap(find.text('COLLECT'));
    await _settle(tester, 1500);
    expect(find.byType(SigRewardReveal), findsNothing);
    expect(shown(), after);
  });

  testWidgets('the Power Spin draws once, saves first, and lands on it', (
    tester,
  ) async {
    final random = _Fixed(0);
    final saves = seededSaves(5);
    await bootToMenu(
      tester,
      saves: saves,
      extra: [spinRandomProvider.overrideWithValue(random)],
    );
    await tester.tap(find.bySemanticsLabel('Power spin, free spin ready'));
    await _settle(tester);
    expect(find.byType(SigSpinGenerator), findsOneWidget);
    await tester.tap(find.text('REWARDS & ODDS'));
    await _settle(tester);
    expect(find.text('25 %'), findsOneWidget, reason: 'odds are published');
    await tester.tap(find.text('GOT IT'));
    await _settle(tester);
    await tester.tap(find.text('SPIN  ·  FREE TODAY'));
    await _settle(tester, 300);
    // Paid and saved before the wheel stops.
    expect(player(tester).wallet.balance, 240);
    expect(find.text('SKIP'), findsOneWidget);
    await _settle(tester, 5800);
    expect(find.text('+40 COINS'), findsOneWidget);
    await tester.tap(find.text('COLLECT'));
    await _settle(tester, 2000);
    expect(find.byType(SigSpinGenerator), findsNothing);
    expect(random.draws, 1);

    await tester.tap(find.bySemanticsLabel('Power spin, used today'));
    await _settle(tester);
    expect(find.text('SPIN  ·  FREE TODAY'), findsNothing);
    expect(find.text('DONE'), findsOneWidget);
    expect(player(tester).wallet.balance, 240);
    expect(random.draws, 1, reason: 'no second draw');
  });

  testWidgets('skipping the spin shows the same saved prize', (tester) async {
    final random = _Fixed(30); // second section: a Hint
    await bootToMenu(
      tester,
      saves: seededSaves(5),
      extra: [spinRandomProvider.overrideWithValue(random)],
    );
    await tester.tap(find.bySemanticsLabel('Power spin, free spin ready'));
    await _settle(tester);
    await tester.tap(find.text('SPIN  ·  FREE TODAY'));
    await _settle(tester, 300);
    await tester.tap(find.text('SKIP'));
    await _settle(tester, 600);
    expect(find.text('×1 HINT'), findsOneWidget);
    expect(player(tester).rewards.spin.lastSection, 1);
  });
}
