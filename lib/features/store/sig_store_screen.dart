import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/app/shell/hub_tab.dart';
import 'package:snap_circuit/app/shell/sig_navigation.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/features/cosmetics/sig_looks_screen.dart';
import 'package:snap_circuit/features/daily/daily_providers.dart';
import 'package:snap_circuit/features/gameplay/player_controller.dart';
import 'package:snap_circuit/features/purchases/purchase_flow.dart';
import 'package:snap_circuit/features/purchases/purchase_providers.dart';
import 'package:snap_circuit/features/purchases/sig_store_offers.dart';
import 'package:snap_circuit/features/rewards/reward_art.dart';
import 'package:snap_circuit/features/settings/feedback_provider.dart';
import 'package:snap_circuit/features/store/sig_confirm_sheet.dart';
import 'package:snap_circuit/features/store/sig_purchase_delivery.dart';
import 'package:snap_circuit/features/store/sig_store.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/player_store.dart';
import 'package:snap_circuit/game/progression/reward_delta.dart';
import 'package:snap_circuit/services/audio/sig_feedback.dart';
import 'package:snap_circuit/shared/signature/booster_label.dart';
import 'package:snap_circuit/shared/signature/sig_ohmi_actor.dart';

/// The Store destination bound to the real save. Every purchase is
/// confirmed first, then saved before the UI shows it (D-059).
class SigStoreScreen extends ConsumerStatefulWidget {
  const SigStoreScreen({super.key});

  static SigStoreData dataOf(
    PlayerState player,
    EconomyConfig config,
    int now,
  ) {
    final lives = player.refreshLives(config, nowMs: now).lives.count;
    return (
      coins: player.wallet.balance,
      lives: lives,
      maxLives: config.maxLives,
      refillCost: config.refillLivesCost,
      offers: [
        for (final pack in config.storePacks)
          (
            pack: pack,
            owned: player.inventory.count(pack.booster),
            unlockLevel: config.boosterUnlockLevels[pack.booster] ?? 1,
            availability: player.packAvailability(pack, config),
          ),
      ],
    );
  }

  @override
  ConsumerState<SigStoreScreen> createState() => _SigStoreScreenState();
}

class _SigStoreScreenState extends ConsumerState<SigStoreScreen> {
  /// True from the first tap until the purchase is settled, so a second
  /// tap cannot open another confirmation or charge twice.
  bool _busy = false;

  /// Ohmi presents while a delivery plays.
  bool _presenting = false;

  @override
  void initState() {
    super.initState();
    // Paid purchases left unfinished (pending, or a crash mid-delivery)
    // are delivered whenever the store opens (Phase 12, D-066).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_settle(() async => null, deliverAll: true));
    });
  }

  /// Runs one real-money step with the busy guard, then tells the player.
  Future<void> _settle(
    Future<PurchaseFlowResult?> Function() step, {
    bool deliverAll = false,
  }) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final result = deliverAll
          ? (await deliverUnfinished(ref) > 0
                ? PurchaseFlowResult.delivered
                : null)
          : await step();
      if (!mounted || result == null) return;
      final good =
          result == PurchaseFlowResult.delivered ||
          result == PurchaseFlowResult.restored;
      ref.read(feedbackProvider).play(good ? SigSound.coin : SigSound.ui);
      ScaffoldMessenger.maybeOf(context)
        ?..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(purchaseFlowMessage(result))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget? _offers(SignaturePalette p, PlayerState player) {
    final listed = ref.watch(storeProductsProvider).value ?? const [];
    if (listed.isEmpty) return null;
    final catalog = ref.read(purchaseCatalogProvider);
    final deals = ref.read(powerDealsProvider);
    final now = ref.read(clockProvider)();
    final active = deals.activeOn(localDayAt(now));
    SigMoneyOffer? offer(String id) {
      for (final store in listed) {
        if (store.id != id) continue;
        if (catalog.byId(id) case final product?) {
          return (product: product, store: store);
        }
      }
      return null;
    }

    final deal = switch (active) {
      final a? => offer(a.deal.productId),
      null => null,
    };
    return SigStoreOffers(
      palette: p,
      deal: switch ((active, deal)) {
        (final a?, final o?) => (
          offer: o,
          title: a.deal.title,
          endsIn: Duration(milliseconds: startOfLocalDay(a.endDay) - now),
        ),
        _ => null,
      },
      testStore: ref.read(acceptSandboxProvider),
      offers: [
        for (final store in listed)
          if (catalog.byId(store.id) case final product?
              when !product.isPowerDeal)
            (product: product, store: store),
      ],
      owned: player.purchases.entitlements,
      enabled: !_busy,
      onBuy: (product) => unawaited(_settle(() => buyProduct(ref, product.id))),
      onRestore: () => unawaited(_settle(() => restoreOwned(ref))),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = SigNavigation.paletteOf(context);
    final player = ref.watch(playerControllerProvider).value?.player;
    if (player == null) return ColoredBox(color: p.backgroundTop);
    final config = ref.read(economyConfigProvider);
    final data = SigStoreScreen.dataOf(
      player,
      config,
      ref.read(clockProvider)(),
    );

    Future<void> confirm(
      String title,
      String detail,
      Widget art,
      int price,
      PlayerOutcome Function(PlayerState, EconomyConfig, int) buy,
      String done,
    ) async {
      if (_busy) return;
      setState(() => _busy = true);
      try {
        await _confirm(p, data.coins, title, detail, art, price, buy, done);
      } finally {
        if (mounted) setState(() => _busy = false);
      }
    }

    return SigStore(
      palette: p,
      data: data,
      ohmiAct: _presenting ? OhmiAct.present : OhmiAct.idle,
      realMoney: _offers(p, player),
      onLooks: () {
        ref.read(feedbackProvider).play(SigSound.ui);
        unawaited(
          Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const SigLooksScreen()),
          ),
        );
      },
      onBuy: (pack) => unawaited(
        confirm(
          '${pack.count} × ${pack.booster.label}',
          'Adds ${_items(pack.count, pack.booster.label)} to your boosters.',
          _productArt(ArtAssets.reward('booster_${pack.booster.code}')),
          pack.price,
          (player, config, now) => player.buyPack(pack, config, nowMs: now),
          '${_items(pack.count, pack.booster.label)} added to your boosters.',
        ),
      ),
      onRefill: () => unawaited(
        confirm(
          'Refill lives',
          'Restores all ${config.maxLives} lives now.',
          _productArt(ArtAssets.reward('lives_refill')),
          config.refillLivesCost,
          (player, config, now) => player.refillLives(config, nowMs: now),
          'Lives refilled.',
        ),
      ),
    );
  }

  Future<void> _confirm(
    SignaturePalette p,
    int balance,
    String title,
    String detail,
    Widget art,
    int price,
    PlayerOutcome Function(PlayerState, EconomyConfig, int) buy,
    String done,
  ) async {
    ref.read(feedbackProvider).play(SigSound.ui);
    final ok = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: p.scrim,
      builder: (sheet) => SigConfirmSheet(
        palette: p,
        title: title,
        detail: detail,
        art: art,
        price: price,
        balance: balance,
        onConfirm: () => Navigator.of(sheet).pop(true),
        onCancel: () => Navigator.of(sheet).pop(false),
        onEarn: () {
          Navigator.of(sheet).pop(false);
          ref.read(hubTabProvider.notifier).select(SigHubTab.levels);
        },
      ),
    );
    if (ok != true || !mounted) return;
    final before = ref.read(playerControllerProvider).value?.player;
    final outcome = await ref
        .read(playerControllerProvider.notifier)
        .command((player, _, config, now) => buy(player, config, now));
    if (!mounted) return;
    if (outcome case PlayerUpdated(:final state) when before != null) {
      // Saved and charged: the workshop meter counts the balance down,
      // and the delivery shows exactly what arrived (Phase 18C).
      final feedback = ref.read(feedbackProvider)..play(SigSound.purchase);
      final config = ref.read(economyConfigProvider);
      final now = ref.read(clockProvider)();
      int held(PlayerState s, RewardLine line) => switch (line) {
        LivesLine() => s.refreshLives(config, nowMs: now).lives.count,
        BoosterLine(:final booster) => s.inventory.count(booster),
        CoinsLine() => s.wallet.balance,
      };
      final lines = RewardDelta.between(before, state).gains;
      setState(() => _presenting = true);
      try {
        await showPurchaseDelivery(
          context,
          lines: lines,
          counts: deliveryCounts(
            lines,
            before: (l) => held(before, l),
            after: (l) => held(state, l),
          ),
          feedback: feedback,
        );
      } finally {
        if (mounted) setState(() => _presenting = false);
      }
      // The delivery itself shows success; screen readers hear it too
      // (Part 2: no redundant success snackbar).
      if (mounted) {
        unawaited(
          SemanticsService.sendAnnouncement(
            View.of(context),
            done,
            Directionality.of(context),
          ),
        );
      }
      return;
    }
    ref.read(feedbackProvider).play(SigSound.invalid);
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Nothing was charged.')));
  }

  /// "1 Hint", "3 Hints", "2 Free Turns".
  static String _items(int count, String label) =>
      count == 1 ? '1 $label' : '$count ${label}s';

  /// The product's own illustration for the confirmation panel.
  static Widget _productArt(String asset) => Image(
    image: ResizeImage(AssetImage(asset), width: RewardArt.decode),
    width: 84,
    height: 84,
    filterQuality: FilterQuality.medium,
  );
}
