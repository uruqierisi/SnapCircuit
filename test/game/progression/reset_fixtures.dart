import 'dart:convert';
import 'dart:io';

import 'package:snap_circuit/game/levels/campaign.dart';
import 'package:snap_circuit/game/levels/campaign_structure.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/save/save_codec.dart';

import '../levels/level_fixtures.dart';

/// The 10,000-level campaign shape with levels 1–3 in memory (enough to
/// decode saves at any level and to play the first levels).
Campaign longCampaign() => Campaign(
  id: 'test',
  version: 1,
  levels: [sampleLevel(1), sampleLevel(2), sampleLevel(3)],
  length: 10000,
);

/// Level ids of campaign levels [from]…[to].
List<String> levelIds(int from, int to) => [
  for (var n = from; n <= to; n++) CampaignStructure.levelId(n),
];

/// An owner-like v10 save (what Phase 18D Part 2 writes): level 347 with
/// partial stars, coins, all five boosters, lives regenerating, claimed
/// Journey Rewards, a Power Spin cooldown, POWER CHARGE progress, events,
/// purchases, cosmetics and a campaign attempt in progress.
String ownerSaveText({int unlockedLevel = 347, Map<String, int>? bestStars}) {
  final base = jsonDecode(
    File('test/fixtures/saves/v10_cosmetics_mid_attempt.json')
        .readAsStringSync(),
  ) as Map<String, Object?>;
  final stars =
      bestStars ??
      {
        for (final (i, id) in levelIds(1, unlockedLevel - 1).indexed)
          id: 1 + i % 3,
      };
  return jsonEncode({
    ...base,
    'progress': {
      'unlockedLevel': unlockedLevel,
      'bestStars': stars,
      'attemptCounter': 912,
    },
    'wallet': {
      'balance': 12345,
      'appliedIds': ['start', 'win:a1', 'win:a911', 'cosmetic:frame.copper'],
    },
    'lives': {'count': 3, 'regenAnchorMs': 1797800000000},
    'inventory': {
      'hammer': 4,
      'hint': 7,
      'undo': 2,
      'shuffle': 5,
      'freeTurn': 3,
    },
    'ads': {
      'day': 20807,
      'watched': 2,
      'tokens': {'dev-a1': 20807, 'dev-a2': 20807},
      'lastRewardedMs': 1797790000000,
      'lastInterstitialMs': 1797780000000,
      'completions': 2,
    },
    'celebrated': [
      'device:lamp',
      'sector:1',
      'world:1',
      'zone:3',
      'event:reactor-20437',
    ],
    'rewards': {
      'journey': {
        'baseline': 0,
        'through': 300,
        'claimed': [320, 340],
      },
      'spin': {'lastDay': 20807, 'lastSection': 4, 'spins': 31},
      'seenDevices': ['lamp', 'fan'],
    },
  });
}

/// [ownerSaveText] decoded as the game would.
PlayerState ownerPlayer({
  int unlockedLevel = 347,
  Map<String, int>? bestStars,
}) => SaveCodec.decodeText(
  ownerSaveText(unlockedLevel: unlockedLevel, bestStars: bestStars),
  longCampaign(),
).state;
