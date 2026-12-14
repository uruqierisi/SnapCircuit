import 'package:snap_circuit/game/levels/campaign_structure.dart';

import 'anomalies.dart';
import 'level_audit.dart';
import 'repetition.dart';
import 'report_tables.dart';
import 'stats.dart';
import 'unproven_probe.dart';

/// Spike section: raw neighbourhood spikes and wave-adjusted spikes.
String spikeSection(List<LevelAudit> levels) {
  final b = StringBuffer();
  final score = [for (final l in levels) l.score.toDouble()];
  final cost = [for (final l in levels) l.cost.toDouble()];
  final rawScore = neighbourhoodSpikes(score);
  final rawCost = neighbourhoodSpikes(cost);
  Object slotKey(int i) =>
      '${levels[i].sector}:${levels[i].number > 100 ? levels[i].waveSlot : i}';
  final slotScore = groupSpikes(score, slotKey);
  final slotCost = groupSpikes(cost, slotKey);
  b
    ..writeln(
      'Raw spikes: proxy > 2 × the median of the surrounding 10 levels '
      '(±5). Wave-adjusted spikes: proxy > 1.5 × the median of the same '
      'wave slot (same last digit) in the same sector, i.e. compared with '
      'levels that are *meant* to be equally hard (levels 101+ only).',
    )
    ..writeln()
    ..write(
      table(
        ['Tier', 'Raw score', 'Raw cost', 'Wave-adj. score', 'Wave-adj. cost'],
        [
          for (final g in groupBy(levels, (l) => tierLabel(l.number)))
            [
              g.label,
              for (final s in [rawScore, rawCost, slotScore, slotCost])
                '${s.where((x) => _in(levels[x.index], g.label)).length}',
            ],
        ],
      ),
    )
    ..writeln()
    ..writeln('Largest wave-adjusted score spikes (top 15 by ratio):')
    ..writeln()
    ..write(_spikeTable(levels, slotScore, 'score'))
    ..writeln()
    ..writeln('Largest raw cost spikes (top 15 by ratio):')
    ..writeln()
    ..write(_spikeTable(levels, rawCost, 'cost'));
  return b.toString();
}

bool _in(LevelAudit l, String tier) => tierLabel(l.number) == tier;

String _spikeTable(List<LevelAudit> levels, List<Spike> spikes, String what) {
  final top = [...spikes]..sort((a, b) => b.ratio.compareTo(a.ratio));
  return table(
    ['Level', 'Wave', 'Board', 'Devices', what, 'Reference median', 'Ratio'],
    [
      for (final s in top.take(15))
        [
          '${levels[s.index].number}',
          waveLabel(levels[s.index].number),
          levels[s.index].shape,
          '${levels[s.index].receivers}',
          f(s.value, 0),
          f(s.reference),
          f(s.ratio, 2),
        ],
    ],
  );
}

/// Plateau section over sector means (levels 101+).
String plateauSection(List<LevelAudit> levels) {
  final v2 = groupBy(
    levels.where((l) => l.number > 100).toList(),
    (l) => '${l.sector}',
  );
  final b = StringBuffer()
    ..writeln(
      'A plateau is a run of ≥ 5 consecutive sectors whose sector mean stays '
      'within ±5 % of the run’s first sector (sectors 2–100, i.e. levels '
      '101–10,000).',
    )
    ..writeln();
  final rows = <List<String>>[];
  for (final (name, of) in <(String, num Function(LevelAudit))>[
    ('stored solution taps', (l) => l.cost),
    ('score', (l) => l.score),
    ('circuit bits', (l) => l.circuitBits),
    ('devices', (l) => l.receivers),
    ('budget pressure', (l) => l.pressure),
  ]) {
    final series = [for (final g in v2) avg(g.levels, of)];
    for (final p in plateaus(series)) {
      rows.add([
        name,
        '${_firstLevel(v2[p.from])}–${_lastLevel(v2[p.to])}',
        '${p.length}',
        f(p.mean, 2),
      ]);
    }
  }
  b.write(
    rows.isEmpty
        ? 'No plateaus found.\n'
        : table(['Proxy', 'Levels', 'Sectors', 'Mean'], rows),
  );
  return b.toString();
}

int _firstLevel(Group g) => g.levels.first.number;
int _lastLevel(Group g) => g.levels.last.number;

/// Repetition section, per tier.
String repetitionSection(List<LevelAudit> levels) {
  final rows = [
    for (final g in [
      ...groupBy(levels, (l) => tierLabel(l.number)),
      (label: '**all**', levels: levels),
    ])
      _repRow(g.label, measureRepetition(g.levels)),
  ];
  return table([
    'Tier',
    'Same size as previous',
    'Same shape as previous',
    'Same signature as previous',
    'Longest same-shape run',
    'Near-duplicate pairs in sector',
    'Distinct shapes / sector (median)',
  ], rows);
}

List<String> _repRow(String label, Repetition r) => [
  label,
  pct(r.sameSizeNext, r.pairs),
  pct(r.sameShapeNext, r.pairs),
  '${r.sameSignatureNext}',
  '${r.longestSameShapeRun}',
  '${r.nearDuplicatePairs} / ${r.sectorPairs} '
      '(${pct(r.nearDuplicatePairs, r.sectorPairs)})',
  f(median(r.distinctShapesPerSector), 0),
];

/// The levels whose stored cost is not proven minimal, with probe results.
String unprovenSection(
  List<LevelAudit> levels,
  List<ProbeResult> probes,
  int? probeNodes,
) {
  final exhausted = levels.where((l) => l.budgetExhausted).toList();
  final feasible = levels.where((l) => l.solverStatus == 'feasible').toList();
  final byNumber = {for (final p in probes) p.number: p};
  final b = StringBuffer()
    ..writeln(
      'Stored solver status: ${levels.where((l) => l.costProven).length} '
      'proven optimal, ${feasible.length} feasible (cost is an upper '
      'bound), ${exhausted.length} search budget exhausted (no solver '
      'answer; the stored witness is verified move by move, its optimality '
      'is **not** proven).',
    )
    ..writeln()
    ..write(
      table(
        ['Group', 'Levels', 'Stored taps', 'Board side', 'Devices'],
        [
          for (final (name, g) in [
            ('proven optimal', levels.where((l) => l.costProven).toList()),
            ('feasible (upper bound)', feasible),
            ('budget exhausted', exhausted),
          ])
            [
              name,
              '${g.length}',
              dist(g, (l) => l.cost).cell(),
              f(avg(g, (l) => l.size), 2),
              f(avg(g, (l) => l.receivers), 2),
            ],
        ],
      ),
    )
    ..writeln()
    ..writeln('Budget-exhausted levels:')
    ..writeln()
    ..write(
      table(
        ['Level', 'Tier', 'Wave', 'Shape', 'Stored taps', 'Budget', 'Probe'],
        [
          for (final l in exhausted)
            [
              '${l.number}',
              tierLabel(l.number).split(' ').first,
              waveLabel(l.number),
              l.shape,
              '${l.cost}',
              '${l.budget}',
              _probeCell(byNumber[l.number], probeNodes),
            ],
        ],
      ),
    );
  if (probes.isNotEmpty) b.write(_probeSummary(probes, probeNodes ?? 0));
  return b.toString();
}

String _probeCell(ProbeResult? p, int? cap) {
  if (p == null) return cap == null ? 'not run' : '–';
  final c = p.cost == null ? '' : ' ${p.cost}';
  return '${p.status.name}$c (${p.millis} ms)';
}

String _probeSummary(List<ProbeResult> probes, int cap) {
  final statuses = <String, int>{};
  for (final p in probes) {
    statuses[p.status.name] = (statuses[p.status.name] ?? 0) + 1;
  }
  final cheaper = probes.where((p) => p.witnessNotOptimal).toList();
  return '\nAudit probe (not written back): ${probes.length} non-proven '
      'levels re-solved with a cap of $cap nodes: '
      '${statuses.entries.map((e) => '${e.key} ${e.value}').join(', ')}. '
      'Proven cheaper than the stored witness: ${cheaper.length}'
      '${cheaper.isEmpty ? '' : ' (${cheaper.map((p) => '${p.number}: ${p.storedCost}→${p.cost}').join(', ')})'}. '
      'Total probe time ${probes.fold(0, (a, p) => a + p.millis) ~/ 1000} s.\n';
}

/// Per-sector appendix.
String sectorAppendix(List<LevelAudit> levels) => table(
  [
    'Sector',
    'Levels',
    'Taps mean',
    'Pressure mean',
    'Devices',
    'Channels',
    'Circuit bits',
    'Score mean',
    'Distinct shapes',
  ],
  [
    for (final g in groupBy(levels, (l) => '${l.sector}'))
      [
        CampaignStructure.sectorLabel(g.levels.first.sector),
        '${g.levels.first.number}–${g.levels.last.number}',
        f(avg(g.levels, (l) => l.cost)),
        f(avg(g.levels, (l) => l.pressure), 2),
        f(avg(g.levels, (l) => l.receivers), 2),
        f(avg(g.levels, (l) => l.channels), 2),
        f(avg(g.levels, (l) => l.circuitBits)),
        f(avg(g.levels, (l) => l.score)),
        '${{for (final l in g.levels) l.shape}.length}',
      ],
  ],
);
