import 'package:snap_circuit/game/circuit/circuit.dart';

/// Parses a whitespace-separated grid of tile tokens such as `S1 C0L E`.
///
/// Token: type code (S, C, T, X, E) + optional orientation digit (default 0)
/// + optional `L` for locked.
Board parseBoard(String grid) {
  final rows = grid
      .trim()
      .split('\n')
      .map((line) => line.trim().split(RegExp(r'\s+')).map(parseTile).toList())
      .toList();
  return Board.fromRows(rows);
}

Tile parseTile(String token) {
  final match = RegExp(r'^([SCTXE])([0-3])?(L)?$').firstMatch(token);
  if (match == null) throw FormatException('Bad tile token', token);
  return Tile(
    TileType.fromCode(match.group(1)!),
    orientation: int.parse(match.group(2) ?? '0'),
    locked: match.group(3) != null,
  );
}

TerminalAnchor at(int row, int col, Direction side) =>
    TerminalAnchor(GridPosition(row, col), side);

PowerSource source(
  String id,
  int row,
  int col,
  Direction side, [
  int channel = 0,
]) => PowerSource(
  id: id,
  anchor: at(row, col, side),
  channel: ChannelId(channel),
);

Receiver receiver(
  String id,
  int row,
  int col,
  Direction side, {
  int channel = 0,
  bool required = true,
  DeviceKind kind = DeviceKind.lamp,
}) => Receiver(
  id: id,
  kind: kind,
  anchor: at(row, col, side),
  channel: ChannelId(channel),
  required: required,
);

CircuitPuzzle puzzle(
  String grid, {
  required List<PowerSource> sources,
  required List<Receiver> receivers,
}) => CircuitPuzzle(
  board: parseBoard(grid),
  sources: sources,
  receivers: receivers,
);

CircuitAnalysis analyze(
  String grid, {
  required List<PowerSource> sources,
  required List<Receiver> receivers,
}) => CircuitAnalyzer.analyze(
  puzzle(grid, sources: sources, receivers: receivers),
);
