import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/economy/balance_presentation.dart';

/// Phase 18F P0: the victory coin counter never shows the reward early
/// and never rolls back (level 52, 18E showcase 08:10-08:15).
void main() {
  group('BalanceHold', () {
    test('without a hold the counter shows the saved balance', () {
      final hold = BalanceHold();
      expect(hold.shown(1580, 0), 1580);
      expect(hold.holding, isFalse);
    });

    test('keeps the pre-win balance while the reward is being saved', () {
      final hold = BalanceHold()..hold(1540);
      // The save has already credited the reward (1580).
      expect(hold.shown(1580, 0), 1540);
      expect(hold.shown(1580, 0.5), 1540);
    });

    test('rises to the saved balance as the coins land, never falling', () {
      final hold = BalanceHold()
        ..hold(1540)
        ..settled(1580);
      final seen = [for (var i = 0; i <= 20; i++) hold.shown(1580, i / 20)];
      expect(seen.first, 1540);
      expect(seen.last, 1580);
      for (var i = 1; i < seen.length; i++) {
        expect(seen[i], greaterThanOrEqualTo(seen[i - 1]));
      }
    });

    test('a landed share going backwards never lowers the counter', () {
      final hold = BalanceHold()
        ..hold(100)
        ..settled(140);
      expect(hold.shown(140, 0.75), 130);
      expect(hold.shown(140, 0.25), 130);
      expect(hold.shown(140, 1), 140);
    });

    test('skipping to the end shows the final balance at once', () {
      final hold = BalanceHold()
        ..hold(1540)
        ..settled(1580);
      expect(hold.shown(1580, 1), 1580);
    });

    test('a zero-coin replay never moves the counter', () {
      final hold = BalanceHold()
        ..hold(900)
        ..settled(900);
      for (var i = 0; i <= 10; i++) {
        expect(hold.shown(900, i / 10), 900);
      }
    });

    test('release (new attempt, failed save, disposal) shows the truth', () {
      final hold = BalanceHold()
        ..hold(1540)
        ..settled(1580)
        ..release();
      expect(hold.shown(1580, 0), 1580);
      expect(hold.holding, isFalse);
    });

    test('a balance changed for another reason is shown as it is', () {
      final hold = BalanceHold()
        ..hold(1540)
        ..settled(1580);
      expect(hold.shown(1500, 0.5), 1500);
    });

    test('never shows more than the player has while saving', () {
      final hold = BalanceHold()..hold(1540);
      expect(hold.shown(1200, 0), 1200);
    });

    test('a second presentation starts from what is on screen', () {
      final hold = BalanceHold()
        ..hold(100)
        ..settled(130);
      final midway = hold.shown(130, 0.5);
      hold
        ..hold(midway)
        ..settled(160);
      expect(hold.shown(160, 0), midway);
      expect(hold.shown(160, 1), 160);
    });

    test('NaN progress is treated as nothing landed yet', () {
      expect(
        BalanceHold.shownDuring(before: 10, after: 20, landed: double.nan),
        10,
      );
    });
  });
}
