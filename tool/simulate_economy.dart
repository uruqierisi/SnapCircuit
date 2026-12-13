import 'dart:io';

import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/levels/levels.dart';

import 'economy/economy_report.dart';
import 'economy/economy_simulator.dart';

/// Simulates player archetypes through the 100-level campaign under the
/// shipped [EconomyConfig] and prints a Markdown audit (Phase 8, D-059).
///
/// Usage: `dart run tool/simulate_economy.dart [--runs N] [--report <md>]`
/// Deterministic: the same runs give the same report.
void main(List<String> args) {
  var runs = 200;
  String? report;
  for (var i = 0; i < args.length; i++) {
    switch (args[i]) {
      case '--runs' when i + 1 < args.length:
        runs = int.tryParse(args[++i]) ?? runs;
      case '--report' when i + 1 < args.length:
        report = args[++i];
      default:
        stderr.writeln('Unknown argument: ${args[i]}');
        exitCode = 2;
        return;
    }
  }
  final campaign = Campaign.parse(
    File('assets/levels/campaign_v1.json').readAsStringSync(),
  );
  final simulator = EconomySimulator(campaign, EconomyConfig.standard);
  final text = EconomyReport.render(simulator, Archetype.standard, runs: runs);
  if (report case final path?) {
    File(path).writeAsStringSync(text);
    stdout.writeln('Wrote $path');
  } else {
    stdout.write(text);
  }
}
