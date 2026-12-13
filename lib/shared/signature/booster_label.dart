import 'package:snap_circuit/game/boosters/booster_type.dart';

/// Display names of the boosters (GDD §12).
extension BoosterLabel on BoosterType {
  String get label => switch (this) {
    BoosterType.hammer => 'Hammer',
    BoosterType.hint => 'Hint',
    BoosterType.freeTurn => 'Free Turn',
    BoosterType.undo => 'Undo',
    BoosterType.shuffle => 'Shuffle',
  };
}
