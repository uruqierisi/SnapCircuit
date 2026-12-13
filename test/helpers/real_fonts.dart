import 'dart:io';

import 'package:flutter/services.dart';

/// Loads the bundled fonts so text measures as it does on a device (tests
/// otherwise render every glyph as a square test-font box). Layout tests
/// that check for clipped labels need real metrics.
Future<void> loadRealFonts() async {
  const families = {
    'SpaceGrotesk': [
      'assets/fonts/space_grotesk/SpaceGrotesk-Regular.ttf',
      'assets/fonts/space_grotesk/SpaceGrotesk-Bold.ttf',
    ],
    'BarlowCondensed': [
      'assets/fonts/barlow_condensed/BarlowCondensed-Bold.ttf',
    ],
  };
  for (final MapEntry(key: family, value: files) in families.entries) {
    final loader = FontLoader(family);
    for (final f in files) {
      final bytes = File(f).readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  }
}
