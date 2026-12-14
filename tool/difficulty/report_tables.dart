import 'dart:math' as math;

import '../campaign/campaign_v2_spec.dart' show Tier, Wave;
import 'level_audit.dart';
import 'stats.dart';

/// A labelled group of levels (world, sector, tier...).
typedef Group = ({String label, List<LevelAudit> levels});

/// Markdown table from [headers] and [rows].
String table(List<String> headers, Iterable<List<String>> rows) {
  final b = StringBuffer()
    ..writeln('| ${headers.join(' | ')} |')
    ..writeln('|${List.filled(headers.length, '---').join('|')}|');
  for (final r in rows) {
    b.writeln('| ${r.join(' | ')} |');
  }
  return b.toString();
}

String f(double v, [int digits = 1]) => v.toStringAsFixed(digits);

String pct(num part, num whole) =>
    whole == 0 ? '–' : '${(100 * part / whole).toStringAsFixed(1)} %';

/// Band label of level [n]: the original 100, then the v2 tiers.
String tierLabel(int n) {
  if (n <= 100) return 'original 1–100';
  final t = Tier.of(n);
  return '${t.name} ${t.from}–${t.to}';
}

/// Wave name of level [n] (levels 1–100 predate the wave design).
String waveLabel(int n) => n <= 100 ? 'original' : Wave.of(n).name;

/// [levels] grouped by [keyOf], in first-seen order.
List<Group> groupBy(
  List<LevelAudit> levels,
  String Function(LevelAudit) keyOf,
) {
  final map = <String, List<LevelAudit>>{};
  for (final l in levels) {
    (map[keyOf(l)] ??= []).add(l);
  }
  return [for (final e in map.entries) (label: e.key, levels: e.value)];
}

Dist dist(List<LevelAudit> g, num Function(LevelAudit) of) =>
    Dist.of(g.map(of));

double avg(List<LevelAudit> g, num Function(LevelAudit) of) => mean(g.map(of));

/// Solution length and move-budget table, one row per group.
String solutionTable(List<Group> groups) => table(
  [
    'Group',
    'Levels',
    'Stored solution taps (mean / median / p90)',
    'Tiles to turn (mean)',
    'Taps per turned tile',
    'Budget (mean)',
    'Slack (mean)',
    'Budget pressure (mean / median / p90)',
    'Not proven optimal (feasible + exhausted)',
  ],
  [
    for (final g in groups)
      [
        g.label,
        '${g.levels.length}',
        dist(g.levels, (l) => l.cost).cell(),
        f(avg(g.levels, (l) => l.tilesToTurn)),
        f(avg(g.levels, (l) => l.tapsPerTile), 2),
        f(avg(g.levels, (l) => l.budget)),
        f(avg(g.levels, (l) => l.slack), 2),
        dist(g.levels, (l) => l.pressure).cell(2),
        '${g.levels.where((l) => l.solverStatus == 'feasible').length} + '
            '${g.levels.where((l) => l.budgetExhausted).length}',
      ],
  ],
);

/// Structural and decision complexity table, one row per group.
String complexityTable(List<Group> groups) => table(
  [
    'Group',
    'Board side',
    'Circuit tiles',
    'Non-straight',
    'Branching (tee+cross)',
    'Powered junctions',
    'Locked',
    'Devices (receivers)',
    'Channels 1/2/3',
    'Search bits',
    'Circuit bits',
    'Solver nodes (median)',
    'Score (mean / median / p90)',
  ],
  [
    for (final g in groups)
      [
        g.label,
        f(avg(g.levels, (l) => l.size), 2),
        f(avg(g.levels, (l) => l.tiles.circuitTiles)),
        f(avg(g.levels, (l) => l.tiles.nonStraight)),
        f(avg(g.levels, (l) => l.tiles.branching), 2),
        f(avg(g.levels, (l) => l.poweredJunctions), 2),
        f(avg(g.levels, (l) => l.tiles.locked), 2),
        f(avg(g.levels, (l) => l.receivers), 2),
        [
          for (var c = 1; c <= 3; c++)
            g.levels.where((l) => l.channels == c).length,
        ].join('/'),
        f(avg(g.levels, (l) => l.searchBits)),
        f(avg(g.levels, (l) => l.circuitBits)),
        f(median(g.levels.map((l) => l.solverNodes)), 0),
        dist(g.levels, (l) => l.score).cell(),
      ],
  ],
);

/// Mean of [of] for each tier (rows) and wave slot (columns).
String waveByTier(
  List<LevelAudit> levels,
  num Function(LevelAudit) of, [
  int digits = 1,
]) {
  final v2 = levels.where((l) => l.number > 100).toList();
  return table(
    ['Tier', for (final w in Wave.values) w.name],
    [
      for (final g in groupBy(v2, (l) => tierLabel(l.number)))
        [
          g.label,
          for (final w in Wave.values)
            f(
              avg(g.levels.where((l) => Wave.of(l.number) == w).toList(), of),
              digits,
            ),
        ],
    ],
  );
}

/// Mean stored solution taps per board size (columns) and tier (rows),
/// with the level count in brackets, and the largest cost seen per size.
String costBySize(List<LevelAudit> levels) {
  final sizes = {for (final l in levels) l.size}.toList()..sort();
  final rows = [
    for (final g in groupBy(levels, (l) => tierLabel(l.number)))
      [
        g.label,
        for (final s in sizes) _sizeCell(g.levels.where((l) => l.size == s)),
      ],
  ];
  rows.add([
    '**max seen**',
    for (final s in sizes)
      '${levels.where((l) => l.size == s).map((l) => l.cost).fold(0, math.max)}',
  ]);
  return table(['Tier', for (final s in sizes) '${s}x$s'], rows);
}

String _sizeCell(Iterable<LevelAudit> ls) {
  final list = ls.toList();
  return list.isEmpty ? '–' : '${f(avg(list, (l) => l.cost))} (${list.length})';
}
