import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/levels/campaign_structure.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/real_fonts.dart';
import '../../helpers/sig_app.dart';

void main() {
  setUpAll(loadRealFonts);

  testWidgets('collected devices show NEW until their card is opened', (
    tester,
  ) async {
    final saves = seededSaves(
      21,
      bestStars: {
        for (var l = 1; l <= 20; l++) CampaignStructure.levelId(l): 3,
      },
    );
    await bootToMenu(tester, saves: saves);
    expect(find.bySemanticsLabel('DEVICES tab, 2 NEW'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('DEVICES tab, 2 NEW'));
    await pumpFrames(tester, total: const Duration(seconds: 1));
    expect(find.textContaining('ORIGINAL SERIES · 2/10'), findsOneWidget);
    final lamp = find.bySemanticsLabel('Basic Lamp, unlocked, new');
    expect(lamp, findsOneWidget);
    await tester.tap(lamp);
    await pumpFrames(tester, total: const Duration(seconds: 1));
    expect(player(tester).rewards.seenDevices, {'lamp'});
    await tester.tap(find.bySemanticsLabel('Back'));
    await pumpFrames(tester, total: const Duration(seconds: 1));
    expect(find.bySemanticsLabel('Basic Lamp, unlocked'), findsOneWidget);
    expect(find.bySemanticsLabel('DEVICES tab, 1 NEW'), findsOneWidget);
  });
}
