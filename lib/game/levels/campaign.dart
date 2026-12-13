import 'dart:convert';

import 'package:snap_circuit/game/levels/campaign_segment.dart';
import 'package:snap_circuit/game/levels/campaign_structure.dart';
import 'package:snap_circuit/game/levels/level_codec.dart';
import 'package:snap_circuit/game/levels/level_definition.dart';
import 'package:snap_circuit/game/levels/level_validator.dart';

/// The campaign: [length] numbered levels, of which only some segments
/// are in memory (Phase 16, D-070). Segment 1 (the original v1 file) is
/// always kept; other segments are loaded on demand and evicted beyond
/// [maxLoadedSegments], so 10,000 levels never sit in memory at once.
///
/// Immutable: loading a segment returns a new [Campaign].
final class Campaign {
  /// A campaign held entirely in memory (the v1 file, tools and tests).
  /// [length] defaults to [levels]; a longer [length] declares levels
  /// that live in segments not loaded yet.
  Campaign({
    required String id,
    required int version,
    required List<LevelDefinition> levels,
    List<LevelDefinition> extras = const [],
    int? length,
  }) : this._(
         id: id,
         version: version,
         length: length ?? levels.length,
         segments: _split(levels),
         recent: const [],
         extras: extras,
       );

  Campaign._({
    required this.id,
    required this.version,
    required this.length,
    required Map<int, List<LevelDefinition>> segments,
    required List<int> recent,
    required List<LevelDefinition> extras,
  }) : _segments = Map.unmodifiable(segments),
       _recent = List.unmodifiable(recent),
       extras = List.unmodifiable(extras);

  /// Supported level file schema.
  static const int schemaVersion = 1;

  /// Generated segments kept in memory besides segment 1.
  static const int maxLoadedSegments = 4;

  final String id;

  /// Content version of this campaign (bumped on any level change).
  final int version;

  /// Numbered levels in the campaign, loaded or not.
  final int length;

  final Map<int, List<LevelDefinition>> _segments;

  /// Loaded generated segments, least recently loaded first.
  final List<int> _recent;

  /// Playable levels outside the numbered campaign (the daily
  /// challenge, Phase 9). Found by [byId], never by [byNumber], and not
  /// part of progress or the campaign file.
  final List<LevelDefinition> extras;

  /// The levels in memory, in order. The whole campaign only when it was
  /// built in memory; use [length] and [byNumber] for the campaign.
  List<LevelDefinition> get levels => List.unmodifiable([
    for (final s in _segments.keys.toList()..sort()) ..._segments[s]!,
  ]);

  /// Segments currently in memory.
  Set<int> get loadedSegments => _segments.keys.toSet();

  static Map<int, List<LevelDefinition>> _split(List<LevelDefinition> all) {
    final out = <int, List<LevelDefinition>>{};
    for (final level in all) {
      (out[CampaignStructure.segmentOf(level.number)] ??= []).add(level);
    }
    return {for (final e in out.entries) e.key: List.unmodifiable(e.value)};
  }

  /// Whether level [number] exists and is in memory.
  bool isLoaded(int number) => byNumber(number) != null;

  LevelDefinition? byId(String id) {
    final number = CampaignStructure.numberOf(id);
    if (number != null) {
      final level = byNumber(number);
      if (level != null && level.id == id) return level;
    }
    for (final level in extras) {
      if (level.id == id) return level;
    }
    return null;
  }

  /// The level with 1-based [number], or null when out of range or not
  /// loaded.
  LevelDefinition? byNumber(int number) {
    if (number < 1 || number > length) return null;
    final segment = _segments[CampaignStructure.segmentOf(number)];
    if (segment == null) return null;
    final index = number - segment.first.number;
    return index >= 0 && index < segment.length ? segment[index] : null;
  }

  /// This campaign with [segment] in memory, evicting the least recently
  /// loaded generated segments beyond [maxLoadedSegments]. Segments in
  /// [pinned] (the active attempt's, the current level's) are never
  /// evicted.
  Campaign withSegment(CampaignSegment segment, {Set<int> pinned = const {}}) {
    final recent = [
      for (final s in _recent)
        if (s != segment.segment) s,
      segment.segment,
    ];
    final segments = {..._segments, segment.segment: segment.levels};
    for (var i = 0; recent.length > maxLoadedSegments && i < recent.length;) {
      if (pinned.contains(recent[i]) || recent[i] == segment.segment) {
        i++;
      } else {
        segments.remove(recent.removeAt(i));
      }
    }
    return Campaign._(
      id: id,
      version: version,
      length: length,
      segments: segments,
      recent: recent,
      extras: extras,
    );
  }

  /// This campaign with [extra] playable by id (replacing one with the
  /// same id).
  Campaign withExtra(LevelDefinition extra) => Campaign._(
    id: id,
    version: version,
    length: length,
    segments: _segments,
    recent: _recent,
    extras: [
      for (final e in extras)
        if (e.id != extra.id) e,
      extra,
    ],
  );

  /// This campaign declared with [length] levels (the index's count).
  Campaign withLength(int length) => Campaign._(
    id: id,
    version: version,
    length: length,
    segments: _segments,
    recent: _recent,
    extras: extras,
  );

  /// Parses and fully validates a campaign file. Throws a
  /// [LevelFormatException] on schema errors or failed validation, so a
  /// broken file can never reach gameplay.
  static Campaign parse(String source) {
    final Object? json;
    try {
      json = jsonDecode(source);
    } on FormatException catch (e) {
      throw LevelFormatException('campaign', 'invalid JSON: ${e.message}');
    }
    return decode(json);
  }

  static Campaign decode(Object? json) {
    if (json is! Map<String, Object?>) {
      throw const LevelFormatException('campaign', 'expected an object');
    }
    const keys = {'schemaVersion', 'campaignId', 'version', 'levels'};
    for (final key in json.keys) {
      if (!keys.contains(key)) {
        throw LevelFormatException('campaign.$key', 'unknown key');
      }
    }
    final schema = json['schemaVersion'];
    if (schema != schemaVersion) {
      throw LevelFormatException(
        'campaign.schemaVersion',
        'unsupported schema $schema (expected $schemaVersion)',
      );
    }
    final id = json['campaignId'];
    final version = json['version'];
    final levels = json['levels'];
    if (id is! String || id.isEmpty) {
      throw const LevelFormatException('campaign.campaignId', 'expected text');
    }
    if (version is! int || version < 1) {
      throw const LevelFormatException('campaign.version', 'expected int ≥ 1');
    }
    if (levels is! List<Object?> || levels.isEmpty) {
      throw const LevelFormatException('campaign.levels', 'expected levels');
    }
    final decoded = [
      for (final (i, level) in levels.indexed)
        LevelCodec.decode(level, 'campaign.levels[$i]'),
    ];
    final issues = LevelValidator.validateAll(decoded);
    if (issues.isNotEmpty) {
      throw LevelFormatException('campaign.levels', issues.join('; '));
    }
    return Campaign(id: id, version: version, levels: decoded);
  }

  Map<String, Object?> toJson() => {
    'schemaVersion': schemaVersion,
    'campaignId': id,
    'version': version,
    'levels': [for (final level in levels) LevelCodec.encode(level)],
  };

  /// Stable, diff-friendly JSON text (two-space indent, trailing newline).
  String encode() =>
      '${const JsonEncoder.withIndent('  ').convert(toJson())}\n';
}
