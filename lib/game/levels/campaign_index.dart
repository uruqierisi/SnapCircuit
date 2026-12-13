import 'package:snap_circuit/game/levels/campaign_structure.dart';
import 'package:snap_circuit/game/levels/level_codec.dart';

/// The bundled campaign's table of contents (Phase 16, D-070): how many
/// segments ship. Read at startup instead of the levels themselves.
final class CampaignIndex {
  const CampaignIndex({required this.version, required this.segments})
    : assert(segments >= 1, 'at least the v1 segment');

  static const String assetPath = 'assets/levels/campaign_index.json';

  final int version;

  /// Segments present: 1 is the original v1 file, 2… are generated.
  final int segments;

  int get length => segments * CampaignStructure.segmentSize;

  Map<String, Object> toJson() => {
    'campaignId': 'main',
    'version': version,
    'segmentSize': CampaignStructure.segmentSize,
    'segments': segments,
    'length': length,
  };

  /// Throws a [LevelFormatException] on anything unexpected.
  static CampaignIndex decode(Object? json) {
    if (json is! Map<String, Object?> ||
        json['campaignId'] != 'main' ||
        json['segmentSize'] != CampaignStructure.segmentSize) {
      throw const LevelFormatException('index', 'unsupported index');
    }
    final version = json['version'];
    final segments = json['segments'];
    const max = CampaignStructure.levels ~/ CampaignStructure.segmentSize;
    if (version is! int ||
        segments is! int ||
        segments < 1 ||
        segments > max ||
        json['length'] != segments * CampaignStructure.segmentSize) {
      throw const LevelFormatException('index', 'invalid counts');
    }
    return CampaignIndex(version: version, segments: segments);
  }
}
