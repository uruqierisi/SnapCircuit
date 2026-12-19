import 'package:flutter/material.dart';
import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/features/cosmetics/sig_looks_banner.dart';
import 'package:snap_circuit/features/rewards/reward_art.dart';
import 'package:snap_circuit/features/store/sig_product_card.dart';
import 'package:snap_circuit/features/store/sig_workshop_header.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/progression/player_store.dart';
import 'package:snap_circuit/shared/signature/booster_label.dart';
import 'package:snap_circuit/shared/signature/sig_icons.dart';
import 'package:snap_circuit/shared/signature/sig_ink.dart';
import 'package:snap_circuit/shared/signature/sig_layers.dart';
import 'package:snap_circuit/shared/signature/sig_ohmi_actor.dart';
import 'package:snap_circuit/shared/signature/sig_widgets.dart';

/// One pack as the store shows it.
typedef SigStoreOffer = ({
  StorePack pack,
  int owned,
  int unlockLevel,
  StoreAvailability availability,
});

/// What the store shows, from real player state.
typedef SigStoreData = ({
  int coins,
  int lives,
  int maxLives,
  int refillCost,
  List<SigStoreOffer> offers,
});

/// The Energy Store (Phase 8, D-059): booster packs and a lives refill,
/// for coins earned in play. Real-money purchases are not part of this
/// version, and the store says so rather than showing disabled offers.
class SigStore extends StatelessWidget {
  const SigStore({
    required this.palette,
    required this.data,
    required this.onBuy,
    required this.onRefill,
    this.realMoney,
    this.onLooks,
    this.meterKey,
    this.ohmiAct = OhmiAct.idle,
    super.key,
  });

  /// The workshop's coin meter (where purchase coins are counted).
  final GlobalKey? meterKey;

  /// Ohmi behind the counter (presents a delivery).
  final OhmiAct ohmiAct;

  final SignaturePalette palette;
  final SigStoreData data;
  final ValueChanged<StorePack> onBuy;
  final VoidCallback onRefill;

  /// The real-money offers (Phase 12), only when a store is available.
  final Widget? realMoney;

  /// Opens the Looks shop (Phase 17.9).
  final VoidCallback? onLooks;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final d = data;
    final full = d.lives >= d.maxLives;
    return Stack(
      children: [
        Positioned.fill(child: SigBackdrop(palette: p)),
        // Not lazy: the store is short, and every section stays built.
        SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SigWorkshopHeader(
                coins: d.coins,
                meterKey: meterKey,
                act: ohmiAct,
              ),
              const SizedBox(height: 14),
              for (final item in [
                if (onLooks case final open?) ...[
                  SigLooksBanner(palette: p, onTap: open),
                  const SizedBox(height: 16),
                ],
                SigHeading(palette: p, text: 'LIVES'),
                const SizedBox(height: 8),
                _Row(
                  palette: p,
                  art: _raster(ArtAssets.reward('lives_refill'), 56),
                  title: 'Refill lives',
                  detail: full
                      ? 'Lives are full (${d.lives}/${d.maxLives})'
                      : '${d.lives}/${d.maxLives} · back to ${d.maxLives} now',
                  price: d.refillCost,
                  action: full ? 'FULL' : null,
                  // Short of coins still opens the panel, which says how
                  // many more are needed (Phase 18B); FULL is a dead end.
                  enabled: !full,
                  onTap: onRefill,
                ),
                const SizedBox(height: 16),
                SigHeading(palette: p, text: 'BOOSTER PACKS'),
                const SizedBox(height: 8),
                SigProductGrid(
                  children: [for (final o in d.offers) _pack(p, o)],
                ),
                if (realMoney case final offers?) ...[
                  const SizedBox(height: 16),
                  offers,
                ],
                const SizedBox(height: 10),
                Text(
                  'Booster packs and refills are bought with coins earned '
                  'in play. Owned boosters are used before coins in a '
                  'level.',
                  style: SigType.body.copyWith(color: p.textMuted),
                ),
                if (realMoney == null) ...[
                  const SizedBox(height: 6),
                  Text(
                    'No real-money purchases in this version.',
                    style: SigType.label.copyWith(color: p.textMuted),
                  ),
                ],
              ])
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: item,
                ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ],
    );
  }

  Widget _pack(SignaturePalette p, SigStoreOffer o) {
    final title = '${o.pack.count} × ${o.pack.booster.label}';
    return SigProductCard(
      palette: p,
      art: _raster(ArtAssets.reward('booster_${o.pack.booster.code}'), 64),
      badge: '×${o.pack.count}',
      title: o.pack.booster.label,
      spokenTitle: title,
      detail: switch (o.availability) {
        StoreAvailability.locked => 'Unlocks at level ${o.unlockLevel}',
        StoreAvailability.full => 'Owned ${o.owned} · bag full',
        _ => 'Owned ${o.owned}',
      },
      price: '${o.pack.price}',
      buyLabel: 'Buy $title for ${o.pack.price} coins',
      action: o.availability == StoreAvailability.locked ? 'LOCKED' : null,
      enabled:
          o.availability == StoreAvailability.available ||
          o.availability == StoreAvailability.unaffordable,
      onTap: () => onBuy(o.pack),
    );
  }

  static Widget _raster(String asset, double size) => Image(
    image: ResizeImage(AssetImage(asset), width: RewardArt.decode),
    width: size,
    height: size,
    filterQuality: FilterQuality.medium,
  );
}

/// Product cards in rows of three (two on narrow screens).
class SigProductGrid extends StatelessWidget {
  const SigProductGrid({required this.children, super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final cols = box.maxWidth < 300 ? 2 : 3;
      const gap = 8.0;
      final w = (box.maxWidth - gap * (cols - 1)) / cols;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [for (final c in children) SizedBox(width: w, child: c)],
      );
    },
  );
}

class _Row extends StatelessWidget {
  const _Row({
    required this.palette,
    required this.art,
    required this.title,
    required this.detail,
    required this.price,
    required this.enabled,
    required this.onTap,
    this.action,
  });

  final SignaturePalette palette;
  final Widget art;
  final String title;
  final String detail;
  final int price;
  final bool enabled;
  final VoidCallback onTap;

  /// Replaces the price on the button (e.g. LOCKED, FULL).
  final String? action;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final label = action ?? '$price';
    return Semantics(
      container: true,
      label: '$title. $detail',
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(SigRadii.panel),
          border: Border.all(color: p.surfaceEdge, width: 1.5),
        ),
        child: Row(
          children: [
            ExcludeSemantics(child: art),
            const SizedBox(width: 12),
            Expanded(
              child: ExcludeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: SigType.body.copyWith(
                        color: p.text,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      detail,
                      style: SigType.label.copyWith(color: p.textMuted),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(
              width: 104,
              child: Semantics(
                container: true,
                button: true,
                enabled: enabled,
                label: action == null
                    ? 'Buy $title for $price coins'
                    : '$title $action',
                excludeSemantics: true,
                child: SigButton(
                  palette: p,
                  label: label,
                  height: 46,
                  icon: action == null
                      ? SigArt(size: 20, draw: (c) => SigIcons.coin(c, p))
                      : null,
                  onPressed: enabled ? onTap : null,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
