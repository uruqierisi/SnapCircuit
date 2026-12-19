import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/app/art/art_rasters.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/game/board/sig_device_art.dart';
import 'package:snap_circuit/shared/signature/sig_widgets.dart';

import '../../helpers/real_fonts.dart';
import '../../helpers/render_png.dart';

final GlobalKey _shot = GlobalKey();

/// Phase 18C Part 2 §2: every collectible device as the app really draws
/// it, with the production illustrations loaded (no drawn fallback):
/// the discovery art (full 384 px file, Discovery Lab) beside the board
/// and collection rendering (`SigDeviceView`, 224 px cache).
void main() {
  setUpAll(loadRealFonts);

  testWidgets('all devices render from production art', (tester) async {
    const cols = 4;
    const devices = DeviceModel.values;
    final rows = (devices.length + cols - 1) ~/ cols;
    tester.view.physicalSize = Size(cols * 200.0 * 2, rows * 130.0 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.runAsync(loadArtRasters);
    for (final d in devices) {
      expect(deviceRasters.of(d), isNotNull, reason: '${d.name} art loaded');
    }
    const p = SignaturePalette.darkMode;
    await tester.pumpWidget(
      RepaintBoundary(
        key: _shot,
        child: MaterialApp(
          home: ColoredBox(
            color: p.backgroundTop,
            child: Wrap(
              children: [
                for (final d in devices)
                  SizedBox(
                    width: 200,
                    height: 130,
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Image.asset(
                              ArtAssets.device(d),
                              width: 96,
                              height: 96,
                            ),
                            SigDeviceView(
                              palette: p,
                              size: 64,
                              state: SigDeviceState(
                                device: d,
                                channel: 0,
                                lit: 1,
                                time: 0,
                                badge: false,
                              ),
                            ),
                          ],
                        ),
                        Text(
                          '${d.name} · ${d.label}',
                          style: SigType.label.copyWith(
                            color: p.text,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    await decodeAll(tester, find.byType(Wrap), [
      for (final d in devices) AssetImage(ArtAssets.device(d)),
    ]);
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(devices, hasLength(31));
    await capturePng(tester, _shot, '31_devices/production_contact_sheet');
  });
}
