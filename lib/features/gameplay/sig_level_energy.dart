import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/cosmetic_looks.dart';
import 'package:snap_circuit/features/gameplay/sig_cue_sound.dart';
import 'package:snap_circuit/game/board/sig_energy.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';
import 'package:snap_circuit/game/cosmetics/cosmetic_catalog.dart';
import 'package:snap_circuit/game/cosmetics/cosmetics_state.dart';
import 'package:snap_circuit/game/energy/energy_assignment.dart';
import 'package:snap_circuit/game/energy/energy_kind.dart';
import 'package:snap_circuit/services/audio/sig_feedback.dart';

/// The gameplay palette of the level on screen (Phase 18E): the theme,
/// restyled by the equipped looks, showing the level's energy identities.
///
/// The result is memoised, so asking again with the same inputs returns
/// the identical palette and the board keeps its cached rasters.
class SigLevelEnergy {
  String? _levelId;
  List<EnergyKind> _kinds = const [];

  SignaturePalette? _memo;
  SignaturePalette? _memoBase;
  CosmeticsState? _memoLooks;
  List<EnergyKind>? _memoKinds;

  /// The identities shown on channels `0, 1, 2…` of the current level.
  List<EnergyKind> get kinds => _kinds;

  /// Points at level [levelId] with [puzzle]; [number] is its campaign
  /// number (null for a daily challenge, which then uses the identities
  /// open at the player's [unlockedLevel]).
  void showLevel(
    String levelId,
    CircuitPuzzle puzzle, {
    required int? number,
    required int unlockedLevel,
  }) {
    if (levelId == _levelId) return;
    _levelId = levelId;
    final channels = channelCount(puzzle);
    _kinds = List.unmodifiable(
      number == null || number < 1
          ? EnergyAssignment.forChallenge(levelId, channels, unlockedLevel)
          : EnergyAssignment.forLevel(number, channels),
    );
  }

  /// [base] restyled by [looks] and the level's identities.
  SignaturePalette palette(SignaturePalette base, CosmeticsState looks) {
    final memo = _memo;
    if (memo != null &&
        identical(base, _memoBase) &&
        looks == _memoLooks &&
        identical(_kinds, _memoKinds)) {
      return memo;
    }
    _memoBase = base;
    _memoLooks = looks;
    _memoKinds = _kinds;
    final styled = CosmeticLooks.palette(base, looks);
    // An equipped energy palette is the player's own choice (bought or
    // earned): it keeps its colours instead of the level's identities.
    final owned = looks.equippedIn(CosmeticCategory.palette) != null;
    return _memo = _kinds.isEmpty || owned ? styled : styled.withEnergy(_kinds);
  }

  /// The sound of board [cue]; a connection on [channel] speaks in that
  /// channel's identity.
  SigSound soundOf(SigCue cue, int channel) => soundOfCue(
    cue,
    kind: _kinds.isEmpty ? null : _kinds[channel % _kinds.length],
  );

  /// Channels `0…n-1` a puzzle uses (its highest channel id plus one).
  static int channelCount(CircuitPuzzle puzzle) {
    var top = 0;
    for (final s in puzzle.sources) {
      if (s.channel.value > top) top = s.channel.value;
    }
    for (final r in puzzle.receivers) {
      if (r.channel.value > top) top = r.channel.value;
    }
    return top + 1;
  }
}
