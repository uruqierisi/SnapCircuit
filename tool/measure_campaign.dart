import 'dart:convert';
import 'dart:io';

import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/levels/campaign_index.dart';
import 'package:snap_circuit/game/levels/campaign_segment.dart';
import 'package:snap_circuit/game/levels/campaign_structure.dart';
import 'package:snap_circuit/game/levels/levels.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/progress_state.dart';
import 'package:snap_circuit/game/progression/progress_view.dart';
import 'package:snap_circuit/game/save/save_codec.dart';

/// Host-side storage and load measurements for the 10,000-level campaign
/// (Phase 16). Device timings come from the emulator integration test.
///
/// Usage: `dart run tool/measure_campaign.dart`
void main() {
  final index = CampaignIndex.decode(
    jsonDecode(File(CampaignIndex.assetPath).readAsStringSync()),
  );
  final v1Text = File('assets/levels/campaign_v1.json').readAsStringSync();
  final w = Stopwatch()..start();
  final v1 = Campaign.parse(v1Text);
  final v1Ms = w.elapsedMicroseconds / 1000;
  var bytes = v1Text.length;
  final parseMs = <double>[];
  // Memory: RSS with the app's bounded cache (segment 1 + 4) versus every
  // segment held at once (what lazy loading avoids). Host VM, indicative.
  final rssV1 = ProcessInfo.currentRss;
  final held = <CampaignSegment>[];
  int? rssCache;
  for (var s = 2; s <= index.segments; s++) {
    final text = File(CampaignSegment.assetPath(s)).readAsStringSync();
    bytes += text.length;
    final t = Stopwatch()..start();
    held.add(CampaignSegment.parse(text, segment: s));
    parseMs.add(t.elapsedMicroseconds / 1000);
    if (held.length == Campaign.maxLoadedSegments) {
      rssCache = ProcessInfo.currentRss;
    }
  }
  final rssAll = ProcessInfo.currentRss;
  final heldLevels = held.fold(0, (n, s) => n + s.levels.length);
  parseMs.sort();
  double q(double p) => parseMs[((parseMs.length - 1) * p).round()];

  // A save that completed every level: the largest the progress map gets.
  final full = v1.withLength(CampaignStructure.levels);
  final player = PlayerState.initial(EconomyConfig.standard, nowMs: 0).copyWith(
    progress: ProgressState(
      unlockedLevel: CampaignStructure.levels,
      bestStars: {
        for (var n = 1; n <= CampaignStructure.levels; n++)
          CampaignStructure.levelId(n): 3,
      },
    ),
  );
  final save = SaveCodec.encodeText(player);
  final d = Stopwatch()..start();
  SaveCodec.decodeText(save, full);
  final decodeMs = d.elapsedMicroseconds / 1000;
  final v = Stopwatch()..start();
  ProgressView.of(player.progress, full);
  final viewMs = v.elapsedMicroseconds / 1000;

  stdout
    ..writeln('segments present: ${index.segments} (${index.length} levels)')
    ..writeln(
      'campaign data: ${(bytes / 1024 / 1024).toStringAsFixed(2)} MiB '
      'uncompressed',
    )
    ..writeln('v1 (segment 1) parse+validate: ${v1Ms.toStringAsFixed(1)} ms')
    ..writeln(
      'segment parse+validate: median ${q(0.5).toStringAsFixed(1)} '
      'ms, p95 ${q(0.95).toStringAsFixed(1)} ms, max '
      '${parseMs.last.toStringAsFixed(1)} ms',
    )
    ..writeln(
      'save with 10,000 completed levels: '
      '${(save.length / 1024).toStringAsFixed(1)} KiB, decode '
      '${decodeMs.toStringAsFixed(1)} ms',
    )
    ..writeln(
      'progress view over 10,000 levels: '
      '${viewMs.toStringAsFixed(2)} ms',
    )
    ..writeln(
      'RSS after segment 1: ${_mib(rssV1)} MiB; with the bounded cache '
      '(+${Campaign.maxLoadedSegments} segments): '
      '${rssCache == null ? 'n/a' : _mib(rssCache)} MiB; with all '
      '${held.length + 1} segments held (${heldLevels + 100} levels): '
      '${_mib(rssAll)} MiB (host VM, indicative)',
    );
}

String _mib(int bytes) => (bytes / 1024 / 1024).toStringAsFixed(1);
