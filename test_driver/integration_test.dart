import 'dart:io';

import 'package:integration_test/integration_test_driver_extended.dart';

/// Host-side driver: saves on-device screenshots to
/// `build/evidence/<name>.png` (gitignored build output).
Future<void> main() => integrationDriver(
  onScreenshot: (name, bytes, [args]) async {
    final file = File('build/evidence/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes);
    stdout.writeln('screenshot: ${file.path}');
    return true;
  },
);
