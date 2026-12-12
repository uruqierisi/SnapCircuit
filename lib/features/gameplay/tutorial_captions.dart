/// Short coaching captions for tutorial levels (campaign `tutorial` keys).
abstract final class TutorialCaptions {
  static const Map<String, String> _captions = {
    'rotate_straight': 'TAP A TILE TO ROTATE IT',
    'rotate_corner': 'CORNERS TURN THE POWER',
    'complete_path': 'CONNECT THE SOURCE TO THE DEVICE',
    'longer_path': 'EVERY TAP COSTS A MOVE',
    'free_puzzle': 'ANY WORKING CIRCUIT WINS',
    'branch_tee': 'T-JUNCTIONS SPLIT THE POWER',
    'locked_tiles': 'LOCKED TILES CANNOT ROTATE',
    'cross_junction': 'CROSSES CONNECT ALL FOUR SIDES',
    'channels': 'MATCH EACH DEVICE TO ITS OWN SOURCE',
  };

  /// The caption for [key], or null when the level teaches nothing new.
  static String? forKey(String? key) => key == null ? null : _captions[key];
}
