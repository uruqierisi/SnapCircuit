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
  // Phase 18D: Material icons (close, info) came out as boxes in host
  // renders because the test font has no icon glyphs. The device build
  // bundles MaterialIcons (uses-material-design); load the SDK's copy so
  // host renders show the real glyphs too.
  final sdk = Platform.environment['FLUTTER_ROOT'];
  final icons = File(
    '$sdk/bin/cache/artifacts/material_fonts/materialicons-regular.otf',
  );
  if (sdk != null && icons.existsSync()) {
    final loader = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.sublistView(icons.readAsBytesSync())));
    await loader.load();
  }
}
