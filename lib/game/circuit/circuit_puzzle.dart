import 'package:snap_circuit/game/circuit/board.dart';
import 'package:snap_circuit/game/circuit/channel_id.dart';
import 'package:snap_circuit/game/circuit/power_source.dart';
import 'package:snap_circuit/game/circuit/receiver.dart';
import 'package:snap_circuit/game/circuit/terminal_anchor.dart';

/// A board together with its power sources and receivers.
///
/// Instances are always structurally valid: the constructor runs [validate]
/// and throws an [InvalidPuzzleException] listing every problem.
final class CircuitPuzzle {
  /// Creates a validated puzzle.
  ///
  /// Throws an [InvalidPuzzleException] if [validate] reports any issue.
  factory CircuitPuzzle({
    required Board board,
    required List<PowerSource> sources,
    required List<Receiver> receivers,
  }) {
    final issues = validate(
      board: board,
      sources: sources,
      receivers: receivers,
    );
    if (issues.isNotEmpty) throw InvalidPuzzleException(issues);
    return CircuitPuzzle._(
      board,
      List.unmodifiable(sources),
      List.unmodifiable(receivers),
    );
  }

  const CircuitPuzzle._(this.board, this.sources, this.receivers);

  @override
  bool operator ==(Object other) =>
      other is CircuitPuzzle &&
      other.board == board &&
      _listEquals(other.sources, sources) &&
      _listEquals(other.receivers, receivers);

  @override
  int get hashCode =>
      Object.hash(board, Object.hashAll(sources), Object.hashAll(receivers));

  @override
  String toString() =>
      'CircuitPuzzle(${board.rows}x${board.cols}, '
      '${sources.length} sources, ${receivers.length} receivers)';

  static bool _listEquals<T>(List<T> a, List<T> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  final Board board;
  final List<PowerSource> sources;
  final List<Receiver> receivers;

  /// The same terminals on a different [board] of identical dimensions.
  ///
  /// Throws an [ArgumentError] if the dimensions differ.
  CircuitPuzzle withBoard(Board board) {
    if (board.rows != this.board.rows || board.cols != this.board.cols) {
      throw ArgumentError(
        'Board must stay ${this.board.rows}x${this.board.cols}',
      );
    }
    return CircuitPuzzle._(board, sources, receivers);
  }

  /// Checks the structural rules of a puzzle and returns every violation,
  /// in a deterministic order. An empty list means the puzzle is valid.
  static List<PuzzleIssue> validate({
    required Board board,
    required List<PowerSource> sources,
    required List<Receiver> receivers,
  }) {
    final issues = <PuzzleIssue>[];
    final anchors = <TerminalAnchor>{};

    void checkAnchor(String id, TerminalAnchor anchor) {
      if (!board.isBoundary(anchor.cell, anchor.side)) {
        issues.add(
          PuzzleIssue(
            PuzzleIssueCode.terminalNotOnBoundary,
            '$id at $anchor must face outward from a boundary cell',
          ),
        );
      }
      if (!anchors.add(anchor)) {
        issues.add(
          PuzzleIssue(
            PuzzleIssueCode.duplicateTerminalAnchor,
            '$id shares anchor $anchor with another terminal',
          ),
        );
      }
    }

    void checkChannel(String id, ChannelId channel) {
      if (channel.value < 0) {
        issues.add(
          PuzzleIssue(
            PuzzleIssueCode.invalidChannel,
            '$id uses negative channel ${channel.value}',
          ),
        );
      }
    }

    final sourceIds = <String>{};
    for (final source in sources) {
      if (!sourceIds.add(source.id)) {
        issues.add(
          PuzzleIssue(
            PuzzleIssueCode.duplicateSourceId,
            'Source id ${source.id} is used more than once',
          ),
        );
      }
      checkAnchor(source.id, source.anchor);
      checkChannel(source.id, source.channel);
    }

    final receiverIds = <String>{};
    for (final receiver in receivers) {
      if (!receiverIds.add(receiver.id)) {
        issues.add(
          PuzzleIssue(
            PuzzleIssueCode.duplicateReceiverId,
            'Receiver id ${receiver.id} is used more than once',
          ),
        );
      }
      checkAnchor(receiver.id, receiver.anchor);
      checkChannel(receiver.id, receiver.channel);
    }

    if (sources.isEmpty) {
      issues.add(
        const PuzzleIssue(PuzzleIssueCode.noSources, 'No power source'),
      );
    }
    if (!receivers.any((r) => r.required)) {
      issues.add(
        const PuzzleIssue(
          PuzzleIssueCode.noRequiredReceivers,
          'No required receiver',
        ),
      );
    }

    final sourceChannels = <ChannelId>{for (final s in sources) s.channel};
    for (final receiver in receivers.where((r) => r.required)) {
      if (!sourceChannels.contains(receiver.channel)) {
        issues.add(
          PuzzleIssue(
            PuzzleIssueCode.missingSourceForChannel,
            '${receiver.id} needs channel ${receiver.channel.value}, '
            'which has no source',
          ),
        );
      }
    }
    return issues;
  }
}

/// Machine-readable category of a [PuzzleIssue].
enum PuzzleIssueCode {
  terminalNotOnBoundary,
  duplicateTerminalAnchor,
  duplicateSourceId,
  duplicateReceiverId,
  invalidChannel,
  noSources,
  noRequiredReceivers,
  missingSourceForChannel,
}

/// One structural problem found by [CircuitPuzzle.validate].
final class PuzzleIssue {
  const PuzzleIssue(this.code, this.message);

  final PuzzleIssueCode code;
  final String message;

  @override
  String toString() => '${code.name}: $message';
}

/// Thrown when constructing a [CircuitPuzzle] from invalid parts.
final class InvalidPuzzleException implements Exception {
  InvalidPuzzleException(List<PuzzleIssue> issues)
    : issues = List.unmodifiable(issues);

  final List<PuzzleIssue> issues;

  @override
  String toString() => 'InvalidPuzzleException: ${issues.join('; ')}';
}
