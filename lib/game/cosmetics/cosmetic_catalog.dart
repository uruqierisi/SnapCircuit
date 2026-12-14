import 'package:snap_circuit/game/levels/campaign_structure.dart';
import 'package:snap_circuit/game/progression/device_roster.dart';

/// Cosmetic categories (Phase 17.9, owner-approved proposal, D-073). Each
/// category is one equip slot. Looks only: no category changes a move,
/// a reward, a booster, a life or a puzzle.
enum CosmeticCategory {
  /// Ring around the profile badge.
  frame('Profile frames', 'FRAMES', 500, 20),

  /// Energy flow colours on the board (channel colours stay distinct).
  palette('Energy palettes', 'ENERGY', 800, 50),

  /// Tile and tray material.
  board('Board themes', 'BOARDS', 1500, 100),

  /// CIRCUIT COMPLETE victory style.
  victory('Victory effects', 'VICTORY', 2500, 250),

  /// World skins: the board frame and backdrop themed on a world's device.
  world('World skins', 'WORLDS', 5000, 1);

  const CosmeticCategory(this.label, this.tab, this.price, this.unlockLevel);

  final String label;

  /// Short tab caption in the shop.
  final String tab;

  /// Coins per item (owner-approved table).
  final int price;

  /// Level the player must reach (unlocked) before this category's items
  /// can be bought. World skins add their own world requirement.
  final int unlockLevel;

  static CosmeticCategory fromName(String name) {
    for (final c in values) {
      if (c.name == name) return c;
    }
    throw FormatException('Unknown cosmetic category', name);
  }
}

/// One purchasable look. [id] is persisted and never changes.
final class CosmeticItem {
  const CosmeticItem(this.id, this.category, this.name, {this.world});

  final String id;
  final CosmeticCategory category;
  final String name;

  /// 0-based world of a world skin.
  final int? world;

  int get price => category.price;

  /// The level that must be unlocked to buy this item.
  int get unlockLevel => switch (world) {
    final w? => CampaignStructure.firstOfWorld(w),
    null => category.unlockLevel,
  };

  /// The world's expansion device a world skin is themed on.
  DeviceModel? get device {
    final w = world;
    if (w == null) return null;
    for (final d in DeviceModel.expansion) {
      if (d.world == w) return d;
    }
    return null;
  }

  @override
  String toString() => 'CosmeticItem($id)';
}

/// The approved line-up: 48 items, 130,400 coins in total
/// (`docs/PHASE17_COSMETICS_PROPOSAL.md`).
abstract final class CosmeticCatalog {
  static const int version = 1;

  static const List<CosmeticItem> frames = [
    CosmeticItem('frame.copper', CosmeticCategory.frame, 'Copper Coil'),
    CosmeticItem('frame.silver', CosmeticCategory.frame, 'Silver Trace'),
    CosmeticItem('frame.gold', CosmeticCategory.frame, 'Gold Contact'),
    CosmeticItem('frame.ruby', CosmeticCategory.frame, 'Ruby Diode'),
    CosmeticItem('frame.emerald', CosmeticCategory.frame, 'Emerald Board'),
    CosmeticItem('frame.sapphire', CosmeticCategory.frame, 'Sapphire Cell'),
    CosmeticItem('frame.ceramic', CosmeticCategory.frame, 'Ceramic Insulator'),
    CosmeticItem('frame.carbon', CosmeticCategory.frame, 'Carbon Weave'),
    CosmeticItem('frame.blueprint', CosmeticCategory.frame, 'Blueprint'),
    CosmeticItem('frame.chrome', CosmeticCategory.frame, 'Midnight Chrome'),
  ];

  static const List<CosmeticItem> palettes = [
    CosmeticItem('palette.ember', CosmeticCategory.palette, 'Ember'),
    CosmeticItem('palette.lime', CosmeticCategory.palette, 'Volt Lime'),
    CosmeticItem('palette.orchid', CosmeticCategory.palette, 'Orchid'),
    CosmeticItem('palette.violet', CosmeticCategory.palette, 'Ultraviolet'),
    CosmeticItem('palette.sunset', CosmeticCategory.palette, 'Sunset Grid'),
    CosmeticItem('palette.glacier', CosmeticCategory.palette, 'Glacier'),
    CosmeticItem('palette.solar', CosmeticCategory.palette, 'Solar Flare'),
    CosmeticItem('palette.mint', CosmeticCategory.palette, 'Mint Current'),
  ];

  static const List<CosmeticItem> boards = [
    CosmeticItem('board.steel', CosmeticCategory.board, 'Brushed Steel'),
    CosmeticItem('board.walnut', CosmeticCategory.board, 'Walnut Bench'),
    CosmeticItem('board.blueprint', CosmeticCategory.board, 'Blueprint Desk'),
    CosmeticItem('board.porcelain', CosmeticCategory.board, 'Porcelain'),
    CosmeticItem('board.carbon', CosmeticCategory.board, 'Carbon Fibre'),
    CosmeticItem('board.brass', CosmeticCategory.board, 'Brass Lab'),
  ];

  static const List<CosmeticItem> victories = [
    CosmeticItem('victory.storm', CosmeticCategory.victory, 'Lightning Storm'),
    CosmeticItem(
      'victory.confetti',
      CosmeticCategory.victory,
      'Spark Confetti',
    ),
    CosmeticItem('victory.rings', CosmeticCategory.victory, 'Shockwave Rings'),
    CosmeticItem('victory.stars', CosmeticCategory.victory, 'Starburst'),
  ];

  static final List<CosmeticItem> worlds = List.unmodifiable([
    for (var w = 0; w < CampaignStructure.worlds; w++)
      CosmeticItem(
        'world.${w + 1}',
        CosmeticCategory.world,
        _worldName(w),
        world: w,
      ),
  ]);

  static String _worldName(int world) {
    for (final d in DeviceModel.expansion) {
      if (d.world == world) return '${d.label} Lab';
    }
    return 'World ${world + 1} Lab';
  }

  static final List<CosmeticItem> all = List.unmodifiable([
    ...frames,
    ...palettes,
    ...boards,
    ...victories,
    ...worlds,
  ]);

  static List<CosmeticItem> of(CosmeticCategory category) => [
    for (final i in all)
      if (i.category == category) i,
  ];

  static CosmeticItem? byId(String id) {
    for (final i in all) {
      if (i.id == id) return i;
    }
    return null;
  }

  /// Coins to own every item.
  static int get totalPrice => all.fold(0, (sum, i) => sum + i.price);
}
