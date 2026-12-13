import 'dart:convert';

import 'package:snap_circuit/game/levels/campaign_structure.dart';
import 'package:snap_circuit/game/levels/level_codec.dart';
import 'package:snap_circuit/game/levels/level_definition.dart';
import 'package:snap_circuit/game/levels/level_validator.dart';

/// One lazily loaded block of campaign levels (Phase 16, D-070): levels
/// [first]…[first] + n − 1 of campaign [campaignId]. Segment 1 is the
/// original v1 file; segments 2…100 are `assets/levels/campaign/`.
final class CampaignSegment {
  CampaignSegment({
    required this.segment,
    required this.version,
    required List<LevelDefinition> levels,
  }) : levels = List.unmodifiable(levels);

  static const int schemaVersion = 1;
  static const String campaignId = 'main';

  final int segment;

  /// Content version of the levels in this segment.
  final int version;
  final List<LevelDefinition> levels;

  int get first => CampaignStructure.firstOfSegment(segment);

  /// Asset path of [segment] ≥ 2.
  static String assetPath(int segment) =>
      'assets/levels/campaign/seg_${segment.toString().padLeft(3, '0')}.json';

  /// Parses and fully validates a segment file: schema, numbering, ids,
  /// and every level's rules. Throws a [LevelFormatException].
  static CampaignSegment parse(String source, {required int segment}) {
    final Object? json;
    try {
      json = jsonDecode(source);
    } on FormatException catch (e) {
      throw LevelFormatException('segment', 'invalid JSON: ${e.message}');
    }
    if (json is! Map<String, Object?>) {
      throw const LevelFormatException('segment', 'expected an object');
    }
    const keys = {
      'schemaVersion',
      'campaignId',
      'version',
      'segment',
      'first',
      'levels',
    };
    for (final key in json.keys) {
      if (!keys.contains(key)) {
        throw LevelFormatException('segment.$key', 'unknown key');
      }
    }
    if (json['schemaVersion'] != schemaVersion ||
        json['campaignId'] != campaignId) {
      throw const LevelFormatException('segment', 'unsupported schema');
    }
    if (json['segment'] != segment) {
      throw LevelFormatException('segment.segment', 'expected $segment');
    }
    final first = CampaignStructure.firstOfSegment(segment);
    if (json['first'] != first) {
      throw LevelFormatException('segment.first', 'expected $first');
    }
    final version = json['version'];
    final raw = json['levels'];
    if (version is! int || version < 1) {
      throw const LevelFormatException('segment.version', 'expected int ≥ 1');
    }
    if (raw is! List<Object?> ||
        raw.isEmpty ||
        raw.length > CampaignStructure.segmentSize) {
      throw const LevelFormatException('segment.levels', 'expected levels');
    }
    final levels = [
      for (final (i, level) in raw.indexed)
        LevelCodec.decode(level, 'segment$segment.levels[$i]'),
    ];
    final issues = [
      for (final (i, level) in levels.indexed) ...[
        ...LevelValidator.validate(level),
        if (level.number != first + i ||
            level.id != CampaignStructure.levelId(first + i))
          LevelIssue(level.id, LevelIssueCode.numberingGap, 'at ${first + i}'),
      ],
    ];
    if (issues.isNotEmpty) {
      throw LevelFormatException('segment$segment', issues.join('; '));
    }
    return CampaignSegment(segment: segment, version: version, levels: levels);
  }

  /// Compact, line-per-level text (stable and diff-friendly).
  String encode() {
    final head = jsonEncode({
      'schemaVersion': schemaVersion,
      'campaignId': campaignId,
      'version': version,
      'segment': segment,
      'first': first,
    });
    final body = [for (final l in levels) jsonEncode(LevelCodec.encode(l))];
    return '${head.substring(0, head.length - 1)},"levels":[\n'
        '${body.join(',\n')}\n]}\n';
  }
}
