import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/shared/signature/sig_victory.dart';
import 'package:snap_circuit/shared/signature/sig_victory_header.dart';
import 'package:snap_circuit/shared/signature/sig_victory_ohmi_layer.dart';

/// Phase 18F.1 §10.1: the victory Ohmi is whole beside the ribbon where
/// it fits, a framed portrait beside the stars where it does not, and it
/// never covers the stars or the ribbon title at any target width.
void main() {
  const ribbonTop = SigVictory.starOverhang + 26;
  final ribbonHeight = SigVictoryRibbon.heightFor(SigVictory.ribbonWidth);

  Rect stars(double w) => Rect.fromLTWH(
    (w - VictoryOhmiPlacement.starRowWidth) / 2,
    0,
    VictoryOhmiPlacement.starRowWidth,
    98,
  );
  Rect ribbon(double w) => Rect.fromLTWH(
    (w - SigVictory.ribbonWidth) / 2,
    ribbonTop,
    SigVictory.ribbonWidth,
    ribbonHeight,
  );

  for (final (width, portrait) in const [
    (320.0, true),
    (360.0, true),
    (390.0, false),
    (393.0, false),
    (411.0, false),
    (412.0, false),
    (600.0, false),
  ]) {
    test('${width.toInt()} dp: ${portrait ? 'portrait' : 'full body'}, '
        'clear of the stars and the ribbon', () {
      final place = VictoryOhmiPlacement.forWidth(width);
      expect(place, isNotNull);
      final p = place!;
      expect(p.portrait, portrait);
      final e = p.envelope;
      expect(e.top, greaterThanOrEqualTo(0), reason: 'below the stars top');
      expect(e.left, greaterThanOrEqualTo(0));
      expect(e.overlaps(stars(width)), isFalse);
      expect(e.overlaps(ribbon(width)), isFalse);
      if (portrait) {
        expect(
          p.height,
          greaterThanOrEqualTo(VictoryOhmiPlacement.minPortrait),
        );
        expect(
          e.bottom,
          greaterThan(SigVictory.starOverhang),
          reason:
              'on '
              'the rim',
        );
      } else {
        expect(p.height, inInclusiveRange(80, 104));
      }
    });
  }

  test('a width with no room shows no Ohmi rather than a cut-off one', () {
    expect(VictoryOhmiPlacement.forWidth(280), isNull);
  });
}
