import 'package:flutter_test/flutter_test.dart';

import 'support/prod_support.dart';
import 'support/qa_support.dart' show note;
import 'support/scene_support.dart';

/// Phase 18F.1 §21.1: one continuous fresh-player take for the recording.
///
/// A brand-new isolated save, launched to Home, then the campaign from
/// level 1 with legal taps from each level's own solution at a steady
/// human-like pace. Every celebration plays and is dismissed with its
/// own button. After levels 5, 12 and 20 the player goes back to Home
/// (pause → MENU) to show the Living World, then presses PLAY again.
/// Nothing is injected or skipped, and the save is never touched during
/// the take. Automated legal-input play: it shows the game, not a
/// player's behaviour. Emulator only, isolated test id (D-057).
void main() {
  const length = Duration(minutes: 12, seconds: 30);
  const homeVisits = {5, 12, 20};

  int level(WidgetTester tester) =>
      int.tryParse(playerOf(tester).active?.levelId.substring(1) ?? '') ?? 0;

  testWidgets('scene fresh_rec', (tester) async {
    if (await qaSceneChoice('none') != 'fresh_rec') return;
    step('start fresh_rec');
    final profile = await ProdProfile.fresh('p18f1_fresh_rec');
    addTearDown(profile.dispose);
    await launchScene(tester, profile);
    await pause(tester, 4000);
    final clock = Stopwatch()..start();
    await playFromHome(tester);
    while (clock.elapsed < length) {
      final n = level(tester);
      step('level $n at ${clock.elapsed.inSeconds}s');
      await pause(tester, 1300);
      await solveLevel(tester, gapMs: 720);
      final popups = await celebrationsUntil(
        tester,
        find.text('NEXT LEVEL'),
        watchMs: 2600,
      );
      if (popups.isNotEmpty) step('popups $n $popups');
      await pause(tester, 2400);
      if (homeVisits.contains(n)) {
        await tester.tap(find.bySemanticsLabel('Pause').first);
        await pause(tester, 1200);
        await tester.tap(find.text('MENU'));
        await until(tester, find.textContaining('PLAY  ·  LEVEL'));
        await pause(tester, 6000);
        await playFromHome(tester);
      } else {
        await tester.tap(find.text('NEXT LEVEL'));
        await celebrationsUntil(tester, boardFinder(), watchMs: 2600);
        await pause(tester, 600);
      }
    }
    // End on Home: the world as this session left it.
    await tester.tap(find.bySemanticsLabel('Pause').first);
    await pause(tester, 1200);
    await tester.tap(find.text('MENU'));
    await until(tester, find.textContaining('PLAY  ·  LEVEL'));
    await pause(tester, 5000);
    note(
      'fresh_rec',
      'reached level ${playerOf(tester).progress.unlockedLevel}'
          ' in ${clock.elapsed.inSeconds}s',
    );
    step('end fresh_rec');
  }, timeout: const Timeout(Duration(minutes: 25)));
}
