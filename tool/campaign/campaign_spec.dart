import 'package:snap_circuit/game/circuit/circuit.dart';
import 'package:snap_circuit/game/generation/generator_params.dart';
import 'package:snap_circuit/game/levels/levels.dart';

/// Source of truth for campaign v1 (GDD §9): handcrafted levels 1–10 and
/// the parameter bands for generated levels 11–100.
///
/// Changing anything here changes the campaign: bump [campaignVersion],
/// regenerate with `dart run tool/generate_campaign.dart` and re-validate.
const String campaignId = 'main';
const int campaignVersion = 1;
const int campaignLength = 100;

/// Generated levels picked as the best of several candidates (curated
/// milestones). Level 10, the first milestone, is handcrafted.
const Set<int> milestoneLevels = {20, 30, 40, 50, 60, 70, 80, 90, 100};

/// Candidates generated per milestone; the highest difficulty score wins.
const int milestoneCandidates = 6;

/// Contextual tutorial shown on the level that introduces a mechanic.
const Map<int, String> tutorialKeys = {
  1: 'rotate_straight',
  2: 'rotate_corner',
  3: 'complete_path',
  4: 'longer_path',
  5: 'free_puzzle',
  8: 'branch_tee',
  16: 'locked_tiles',
  36: 'cross_junction',
  41: 'channels',
};

/// A designed level: its solved board and how far each tile is scrambled.
final class HandcraftedLevel {
  const HandcraftedLevel({
    required this.number,
    required this.difficulty,
    required this.solved,
    required this.taps,
    required this.sources,
    required this.receivers,
  });

  final int number;
  final Difficulty difficulty;

  /// Solved tile tokens, one string per row.
  final List<String> solved;

  /// Clockwise taps from the start to [solved], one digit per tile. The
  /// start orientation is the solved one turned back by this many steps.
  final List<String> taps;
  final List<PowerSource> sources;
  final List<Receiver> receivers;
}

PowerSource _src(int row, int col, Direction side, [int channel = 0]) =>
    PowerSource(
      id: 's${channel + 1}',
      anchor: TerminalAnchor(GridPosition(row, col), side),
      channel: ChannelId(channel),
    );

Receiver _rcv(String id, DeviceKind kind, int row, int col, Direction side) =>
    Receiver(
      id: id,
      kind: kind,
      anchor: TerminalAnchor(GridPosition(row, col), side),
    );

const _n = Direction.north;
const _e = Direction.east;
const _s = Direction.south;
const _w = Direction.west;

final List<HandcraftedLevel> handcraftedLevels = [
  HandcraftedLevel(
    number: 1,
    difficulty: Difficulty.tutorial,
    solved: const ['E0 E0 E0', 'S1 S1 S1', 'E0 E0 E0'],
    taps: const ['000', '010', '000'],
    sources: [_src(1, 0, _w)],
    receivers: [_rcv('r1', DeviceKind.lamp, 1, 2, _e)],
  ),
  HandcraftedLevel(
    number: 2,
    difficulty: Difficulty.tutorial,
    solved: const ['E0 S0 E0', 'E0 C0 S1', 'E0 E0 E0'],
    taps: const ['000', '020', '000'],
    sources: [_src(0, 1, _n)],
    receivers: [_rcv('r1', DeviceKind.lamp, 1, 2, _e)],
  ),
  HandcraftedLevel(
    number: 3,
    difficulty: Difficulty.tutorial,
    solved: const ['C2 E0 E0', 'S0 E0 E0', 'C0 S1 S1'],
    taps: const ['100', '100', '010'],
    sources: [_src(0, 0, _w)],
    receivers: [_rcv('r1', DeviceKind.fan, 2, 2, _e)],
  ),
  HandcraftedLevel(
    number: 4,
    difficulty: Difficulty.tutorial,
    solved: const ['S1 S1 C2', 'C1 S1 C3', 'C0 S1 S1'],
    taps: const ['011', '101', '010'],
    sources: [_src(0, 0, _w)],
    receivers: [_rcv('r1', DeviceKind.lamp, 2, 2, _e)],
  ),
  HandcraftedLevel(
    number: 5,
    difficulty: Difficulty.tutorial,
    solved: const ['C1 T0 S0', 'S1 S1 C3', 'C0 S0 C2'],
    taps: const ['211', '102', '312'],
    sources: [_src(1, 0, _w)],
    receivers: [_rcv('r1', DeviceKind.robot, 0, 2, _n)],
  ),
  HandcraftedLevel(
    number: 6,
    difficulty: Difficulty.easy,
    solved: const ['S1 C2 C1', 'T1 S0 S0', 'C0 C0 S1'],
    taps: const ['121', '210', '311'],
    sources: [_src(0, 0, _w)],
    receivers: [_rcv('r1', DeviceKind.battery, 2, 2, _e)],
  ),
  HandcraftedLevel(
    number: 7,
    difficulty: Difficulty.easy,
    solved: const ['C2 C1 S1', 'C1 C3 T2', 'S0 S1 C3'],
    taps: const ['131', '221', '112'],
    sources: [_src(2, 0, _s)],
    receivers: [_rcv('r1', DeviceKind.fan, 0, 2, _e)],
  ),
  HandcraftedLevel(
    number: 8,
    difficulty: Difficulty.easy,
    solved: const ['C0 C1 S1', 'S1 T2 C2', 'S0 C0 S1'],
    taps: const ['211', '123', '120'],
    sources: [_src(1, 0, _w)],
    receivers: [
      _rcv('r1', DeviceKind.lamp, 0, 2, _e),
      _rcv('r2', DeviceKind.lamp, 2, 2, _e),
    ],
  ),
  HandcraftedLevel(
    number: 9,
    difficulty: Difficulty.easy,
    solved: const ['C2 S0 T1', 'C1 T3 S1', 'C3 S1 C0'],
    taps: const ['112', '321', '211'],
    sources: [_src(0, 1, _n)],
    receivers: [
      _rcv('r1', DeviceKind.robot, 2, 0, _w),
      _rcv('r2', DeviceKind.fan, 1, 2, _e),
    ],
  ),
  HandcraftedLevel(
    number: 10,
    difficulty: Difficulty.easy,
    solved: const ['S0 T0 S0', 'C0 S1 T2', 'C1 S1 S0'],
    taps: const ['121', '213', '111'],
    sources: [_src(2, 2, _s)],
    receivers: [
      _rcv('r1', DeviceKind.battery, 0, 0, _n),
      _rcv('r2', DeviceKind.lamp, 0, 2, _n),
    ],
  ),
];

/// Parameters of one generated level band (GDD §9 campaign table).
final class GeneratedBand {
  const GeneratedBand({
    required this.from,
    required this.to,
    required this.size,
    required this.difficulty,
    required this.receivers,
    required this.channels,
    required this.locked,
    required this.empty,
    required this.cost,
    this.allowCross = false,
    this.requireCross = false,
  });

  final int from;
  final int to;
  final int size;
  final Difficulty difficulty;

  /// Inclusive ranges, cycled through by level number for variety.
  final (int, int) receivers;
  final (int, int) channels;
  final (int, int) locked;
  final (int, int) empty;

  /// Accepted solution cost range.
  final (int, int) cost;
  final bool allowCross;

  /// The level must power at least one cross tile (mechanic introduction).
  final bool requireCross;

  bool contains(int number) => number >= from && number <= to;
}

const List<GeneratedBand> generatedBands = [
  GeneratedBand(
    from: 11,
    to: 15,
    size: 4,
    difficulty: Difficulty.easy,
    receivers: (1, 2),
    channels: (1, 1),
    locked: (0, 0),
    empty: (0, 2),
    cost: (5, 10),
  ),
  GeneratedBand(
    from: 16,
    to: 20,
    size: 4,
    difficulty: Difficulty.medium,
    receivers: (2, 2),
    channels: (1, 1),
    locked: (1, 2),
    empty: (0, 2),
    cost: (6, 12),
  ),
  GeneratedBand(
    from: 21,
    to: 35,
    size: 4,
    difficulty: Difficulty.medium,
    receivers: (2, 3),
    channels: (1, 1),
    locked: (1, 3),
    empty: (0, 2),
    cost: (8, 14),
  ),
  GeneratedBand(
    from: 36,
    to: 40,
    size: 5,
    difficulty: Difficulty.medium,
    receivers: (2, 3),
    channels: (1, 1),
    locked: (1, 2),
    empty: (1, 2),
    cost: (9, 16),
    allowCross: true,
    requireCross: true,
  ),
  GeneratedBand(
    from: 41,
    to: 50,
    size: 5,
    difficulty: Difficulty.hard,
    receivers: (2, 4),
    channels: (2, 2),
    locked: (1, 3),
    empty: (1, 3),
    cost: (10, 18),
    allowCross: true,
  ),
  GeneratedBand(
    from: 51,
    to: 60,
    size: 5,
    difficulty: Difficulty.hard,
    receivers: (3, 4),
    channels: (1, 2),
    locked: (2, 3),
    empty: (1, 3),
    cost: (12, 20),
    allowCross: true,
  ),
  GeneratedBand(
    from: 61,
    to: 70,
    size: 6,
    difficulty: Difficulty.hard,
    receivers: (3, 4),
    channels: (1, 2),
    locked: (2, 4),
    empty: (2, 4),
    cost: (14, 24),
    allowCross: true,
  ),
  GeneratedBand(
    from: 71,
    to: 90,
    size: 6,
    difficulty: Difficulty.advanced,
    receivers: (4, 5),
    channels: (2, 3),
    locked: (2, 4),
    empty: (2, 4),
    cost: (16, 28),
    allowCross: true,
  ),
  GeneratedBand(
    from: 91,
    to: 100,
    size: 7,
    difficulty: Difficulty.expert,
    receivers: (5, 6),
    channels: (2, 3),
    locked: (3, 5),
    empty: (3, 5),
    cost: (20, 34),
    allowCross: true,
  ),
];

GeneratedBand bandFor(int number) =>
    generatedBands.firstWhere((band) => band.contains(number));

int _cycle((int, int) range, int number, int salt) {
  final span = range.$2 - range.$1 + 1;
  return range.$1 + (number * 7 + salt) % span;
}

/// Generator parameters for generated level [number]: values cycle through
/// each band range so neighbouring levels differ.
GeneratorParams generatorParamsFor(int number) {
  final band = bandFor(number);
  final channels = number == 41 ? 2 : _cycle(band.channels, number, 1);
  final receivers = _cycle(band.receivers, number, 3);
  return GeneratorParams(
    rows: band.size,
    cols: band.size,
    channels: channels,
    receivers: receivers < channels ? channels : receivers,
    allowCross: band.allowCross,
    lockedTiles: number == 16 ? 2 : _cycle(band.locked, number, 5),
    emptyCells: _cycle(band.empty, number, 2),
    minCost: band.cost.$1,
    maxCost: band.cost.$2,
  );
}
