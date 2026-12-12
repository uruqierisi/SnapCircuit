import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Bundled third-party licences that are not provided by Dart packages.
///
/// SIL OFL 1.1 requires the licence to accompany the fonts; registering them
/// makes them visible on Flutter's licence page (future Settings → About).
abstract final class BundledLicenses {
  static const Map<String, String> fontLicenseAssets = {
    'Space Grotesk': 'assets/fonts/space_grotesk/OFL.txt',
    'Barlow Condensed': 'assets/fonts/barlow_condensed/OFL.txt',
  };

  static void register({AssetBundle? bundle}) {
    final source = bundle ?? rootBundle;
    LicenseRegistry.addLicense(() async* {
      for (final entry in fontLicenseAssets.entries) {
        final text = await source.loadString(entry.value);
        yield LicenseEntryWithLineBreaks([entry.key], text);
      }
    });
  }
}
