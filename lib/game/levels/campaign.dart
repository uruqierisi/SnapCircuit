import 'dart:convert';

import 'package:snap_circuit/game/levels/level_codec.dart';
import 'package:snap_circuit/game/levels/level_definition.dart';
import 'package:snap_circuit/game/levels/level_validator.dart';

/// An ordered, validated list of levels loaded from one campaign file.
final class Campaign {
  Campaign({
    required this.id,
    required this.version,
    required List<LevelDefinition> levels,
    List<LevelDefinition> extras = const [],
  }) : levels = List.unmodifiable(levels),
       extras = List.unmodifiable(extras);

  /// Supported level file schema.
  static const int schemaVersion = 1;

  final String id;

  /// Content version of this campaign file (bumped on any level change).
  final int version;
  final List<LevelDefinition> levels;

  /// Playable levels outside the numbered campaign (the daily
  /// challenge, Phase 9). Found by [byId], never by [byNumber], and not
  /// part of progress or the campaign file.
  final List<LevelDefinition> extras;

  LevelDefinition? byId(String id) {
    for (final level in levels) {
      if (level.id == id) return level;
    }
    for (final level in extras) {
      if (level.id == id) return level;
    }
    return null;
  }

  /// This campaign with [extra] playable by id (replacing one with the
  /// same id).
  Campaign withExtra(LevelDefinition extra) => Campaign(
    id: id,
    version: version,
    levels: levels,
    extras: [
      for (final e in extras)
        if (e.id != extra.id) e,
      extra,
    ],
  );

  /// The level with 1-based [number], or null.
  LevelDefinition? byNumber(int number) =>
      number >= 1 && number <= levels.length ? levels[number - 1] : null;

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
