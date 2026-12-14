// Dev-only (Phase 18.3): illustrated devices in their board states, at
// album size and at the 7×7 board cell size. See island_preview_test.dart.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/art/device_rasters.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/game/board/sig_device_art.dart';
import 'package:snap_circuit/shared/signature/sig_widgets.dart';

void main() {
  for (final dark in [false, true]) {
    testWidgets('devices dark=$dark', (tester) async {
      tester.view.physicalSize = const Size(1200, 2600);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      await tester.runAsync(DeviceRasters.load);
      final p = dark ? SignaturePalette.darkMode : SignaturePalette.light;
      Widget cell(
        DeviceModel d,
        double size, {
        double lit = 0,
        bool wrong = false,
      }) => SigDeviceView(
        palette: p,
        size: size,
        state: SigDeviceState(
          device: d,
          channel: d.index % 4,
          lit: lit,
          wrong: wrong,
          time: 1.3,
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          home: ColoredBox(
            color: p.backgroundTop,
            child: Wrap(
              children: [
                for (final d in DeviceModel.values)
                  Padding(
                    padding: const EdgeInsets.all(2),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        cell(d, 44),
                        cell(d, 44, lit: 1),
                        cell(d, 30, wrong: true, lit: 0.3),
                        cell(d, 24, lit: 1),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
      await tester.pump();
      await expectLater(
        find.byType(Wrap),
        matchesGoldenFile('goldens/devices_${dark ? 'dark' : 'light'}.png'),
      );
    });
  }
}
