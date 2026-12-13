import 'package:snap_circuit/design_lab/board/lab_scene.dart';
import 'package:snap_circuit/game/levels/campaign.dart';
import 'package:snap_circuit/game/levels/level_definition.dart';

/// Real campaign board states for the Concept D previews. Every state is
/// reached by applying real taps through the engine, never fabricated.
final class SigScenes {
  SigScenes(this.campaign);

  final Campaign campaign;

  LevelDefinition level(int n) => campaign.byNumber(n) ?? campaign.levels.first;

  LabScene start(int n) => LabScene.start(level(n));

  /// [n] with every solution tap but [spare].
  LabScene nearly(int n, {int spare = 1}) => start(n).afterSolutionTaps(-spare);

  /// [n] with about [fraction] of its solution applied.
  LabScene partial(int n, double fraction) {
    final s = start(n);
    return s.afterSolutionTaps((s.solutionTaps().length * fraction).round());
  }

  LabScene solved(int n) => start(n).afterSolutionTaps(1 << 20);

  /// [n] after the solution minus two taps, then spent on a wrong tile until
  /// no moves remain: a real Out of Moves board.
  LabScene outOfMoves(int n) {
    var s = nearly(n, spare: 2);
    final taps = s.solutionTaps();
    final waste = s.board.positions.firstWhere(
      (p) => s.board.tileAt(p).isRotatable && !taps.contains(p),
      orElse: () => taps.last,
    );
    while (s.movesLeft > 0) {
      final next = s.tap(waste);
      if (next.solved || identical(next, s)) break;
      s = next;
    }
    return s;
  }

  /// [n] spent down to [left] moves on a wrong tile, circuit still open.
  LabScene lowMoves(int n, int left) {
    var s = partial(n, 0.5);
    final taps = s.solutionTaps();
    final waste = s.board.positions.firstWhere(
      (p) => s.board.tileAt(p).isRotatable && !taps.contains(p),
      orElse: () => taps.last,
    );
    while (s.movesLeft > left) {
      final next = s.tap(waste);
      if (next.solved || identical(next, s)) break;
      s = next;
    }
    return s;
  }

  /// First level number from [from] whose start board matches [test].
  int firstLevel(bool Function(LabScene s) test, {int from = 1}) {
    for (final l in campaign.levels) {
      if (l.number < from) continue;
      if (test(LabScene.start(l))) return l.number;
    }
    return from;
  }

  int get multiChannelLevel => firstLevel((s) => s.multiChannel, from: 30);

  int get lockedLevel => firstLevel(
    (s) => s.board.positions.where((p) => s.board.tileAt(p).locked).length >= 3,
    from: 20,
  );
}
