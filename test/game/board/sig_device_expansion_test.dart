import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/game/board/sig_device_art.dart';

/// Phase 17 expansion artwork: every model paints off, igniting and on at
/// board size and at collection (detail) size, and its powered look
/// differs visibly from its unpowered one.
void main() {
  Future<Uint8List> raster(
    SigDeviceState s,
    SignaturePalette palette,
    double extent,
  ) async {
    final side = (extent * 2.6).ceil();
    final recorder = PictureRecorder();
    SigDeviceArt.draw(
      Canvas(recorder),
      Offset(side / 2, side / 2),
      extent,
      s,
      palette,
    );
    final image = recorder.endRecording().toImageSync(side, side);
    final bytes = await image.toByteData();
    image.dispose();
    return (bytes ?? ByteData(0)).buffer.asUint8List();
  }

  test('there are twenty expansion models', () {
    expect(DeviceModel.expansion, hasLength(20));
  });

  for (final palette in [SignaturePalette.light, SignaturePalette.darkMode]) {
    final name = palette.dark ? 'dark' : 'light';
    for (final d in DeviceModel.expansion) {
      test('${d.name} paints off, igniting and on in $name', () async {
        for (final extent in [22.0, SigDeviceArt.detailFrom + 18]) {
          final off = await raster(
            SigDeviceState(device: d, channel: 2, time: 1.2),
            palette,
            extent,
          );
          final igniting = await raster(
            SigDeviceState(device: d, channel: 2, lit: 1, since: 0.1),
            palette,
            extent,
          );
          final on = await raster(
            SigDeviceState(device: d, channel: 2, lit: 1, since: 2, time: 2),
            palette,
            extent,
          );
          expect(off, isNotEmpty);
          expect(igniting, hasLength(off.length));
          expect(on, isNot(equals(off)), reason: '${d.name} at $extent');
        }
      });
    }
  }
}
