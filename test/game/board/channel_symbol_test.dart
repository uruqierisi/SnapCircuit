import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/board/channel_symbol.dart';

void main() {
  group('ChannelSymbol', () {
    test('each channel has a distinct, wrapping symbol', () {
      final n = ChannelSymbol.values.length;
      final symbols = {for (var i = 0; i < n; i++) ChannelSymbol.forChannel(i)};
      expect(symbols, hasLength(n));
      expect(ChannelSymbol.forChannel(n), ChannelSymbol.forChannel(0));
    });

    test('every symbol is a compact shape around its centre', () {
      for (final s in ChannelSymbol.values) {
        final bounds = s.path(Offset.zero, 10).getBounds();
        expect(bounds.isEmpty, isFalse, reason: s.label);
        expect(bounds.width, lessThanOrEqualTo(23), reason: s.label);
        expect(bounds.height, lessThanOrEqualTo(23), reason: s.label);
      }
    });
  });
}
