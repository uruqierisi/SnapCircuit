import 'dart:io';

import 'campaign/campaign_builder.dart';

/// Regenerates `assets/levels/campaign_v1.json` from the campaign spec.
///
/// Usage: `dart run tool/generate_campaign.dart [--check]`
/// With `--check` the file is not written; the command fails if the
/// committed file differs from a fresh build (reproducibility check).
Future<void> main(List<String> args) async {
  const path = 'assets/levels/campaign_v1.json';
  final watch = Stopwatch()..start();
  final campaign = buildCampaign(log: stdout.writeln);
  final text = campaign.encode();
  stdout.writeln(
    'Built ${campaign.levels.length} levels in '
    '${watch.elapsedMilliseconds} ms',
  );
  final file = File(path);
  if (args.contains('--check')) {
    final same = file.existsSync() && file.readAsStringSync() == text;
    stdout.writeln(same ? 'Reproducible: $path matches.' : 'MISMATCH: $path');
    exitCode = same ? 0 : 1;
    return;
  }
  await file.parent.create(recursive: true);
  await file.writeAsString(text);
  stdout.writeln('Wrote $path');
}
