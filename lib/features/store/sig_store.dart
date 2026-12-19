import 'package:flutter/material.dart';
import 'package:snap_circuit/app/art/art_rasters.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/features/cosmetics/sig_looks_banner.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/progression/player_store.dart';
import 'package:snap_circuit/shared/signature/booster_label.dart';
import 'package:snap_circuit/shared/signature/sig_booster_art.dart';
import 'package:snap_circuit/shared/signature/sig_icons.dart';
import 'package:snap_circuit/shared/signature/sig_ink.dart';
import 'package:snap_circuit/shared/signature/sig_layers.dart';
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
    super.key,
  });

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
        SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'ENERGY STORE',
                      style: SigType.headline.copyWith(color: p.text),
                    ),
                  ),
                  SigCoinCount(palette: p, amount: d.coins, size: 24),
                ],
              ),
              const SizedBox(height: 14),
              if (onLooks case final open?) ...[
                SigLooksBanner(palette: p, onTap: open),
                const SizedBox(height: 16),
              ],
              SigHeading(palette: p, text: 'LIVES'),
              const SizedBox(height: 8),
              _Row(
                palette: p,
                art: SigArt(
                  size: 44,
                  draw: (c) {
                    final art = iconRasters.of(IconArt.livesRefill);
                    if (!paintUnitImage(c, art)) SigIcons.heart(c, p);
                  },
                ),
                title: 'Refill lives',
                detail: full
                    ? 'Lives are full (${d.lives}/${d.maxLives})'
                    : '${d.lives}/${d.maxLives} · back to ${d.maxLives} now',
                price: d.refillCost,
                action: full ? 'FULL' : null,
                // Short of coins still opens the panel, which says how many more
                // are needed (Phase 18B); only FULL is a dead end.
                enabled: !full,
                onTap: onRefill,
              ),
              const SizedBox(height: 16),
              SigHeading(palette: p, text: 'BOOSTER PACKS'),
              const SizedBox(height: 8),
              for (final o in d.offers) ...[
                _Row(
                  palette: p,
                  art: SigArt(
                    size: 44,
                    draw: (c) => SigBoosterArt.paint(c, p, o.pack.booster),
                  ),
                  title: '${o.pack.count} × ${o.pack.booster.label}',
                  detail: switch (o.availability) {
                    StoreAvailability.locked =>
                      'Unlocks at level ${o.unlockLevel}',
                    StoreAvailability.full => 'Owned ${o.owned} · bag full',
                    _ => 'Owned ${o.owned}',
                  },
                  price: o.pack.price,
                  action: o.availability == StoreAvailability.locked
                      ? 'LOCKED'
                      : null,
                  enabled:
                      o.availability == StoreAvailability.available ||
                      o.availability == StoreAvailability.unaffordable,
                  onTap: () => onBuy(o.pack),
                ),
                const SizedBox(height: 8),
              ],
              if (realMoney case final offers?) ...[
                const SizedBox(height: 8),
                offers,
              ],
              const SizedBox(height: 8),
              Text(
                'Booster packs and refills are bought with coins earned in '
                'play. '
                'Owned boosters are used before coins in a level.',
                style: SigType.body.copyWith(color: p.textMuted),
              ),
              if (realMoney == null) ...[
                const SizedBox(height: 6),
                Text(
                  'No real-money purchases in this version.',
                  style: SigType.label.copyWith(color: p.textMuted),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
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
