import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/app/shell/progress_provider.dart';
import 'package:snap_circuit/app/shell/sig_navigation.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/features/gameplay/player_controller.dart';
import 'package:snap_circuit/features/journey/journey_providers.dart';
import 'package:snap_circuit/features/journey/sig_journey_node.dart';
import 'package:snap_circuit/features/rewards/reward_art.dart';
import 'package:snap_circuit/features/rewards/sig_reward_reveal.dart';
import 'package:snap_circuit/features/settings/feedback_provider.dart';
import 'package:snap_circuit/game/economy/journey_rewards.dart';
import 'package:snap_circuit/game/levels/campaign_structure.dart';
import 'package:snap_circuit/game/progression/player_journey.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/progress_view.dart';
import 'package:snap_circuit/game/progression/reward_delta.dart';
import 'package:snap_circuit/services/audio/sig_feedback.dart';
import 'package:snap_circuit/shared/signature/sig_button.dart';
import 'package:snap_circuit/shared/signature/sig_layers.dart';
import 'package:snap_circuit/shared/signature/sig_pressable.dart';
import 'package:snap_circuit/shared/signature/sig_reward_flight.dart';

/// Journey Rewards (Phase 17, D-072): the campaign as one power line with
/// a terminal every ten levels, bound to the real save. The track is a
/// lazy list of fixed-height rows, so only the rows on screen are built
/// out of 1,000; it opens on the player's next node.
class SigJourneyScreen extends ConsumerStatefulWidget {
  const SigJourneyScreen({super.key});

  @override
  ConsumerState<SigJourneyScreen> createState() => _SigJourneyScreenState();
}

class _SigJourneyScreenState extends ConsumerState<SigJourneyScreen> {
  ScrollController? _scroll;
  bool _busy = false;

  /// The balance the header shows while a claim is being presented: the
  /// claim saves at once, but the counter only moves when the coins land
  /// (the victory convention, 18F REWARD-002). Null shows the wallet.
  int? _heldBalance;
  final GlobalKey _coinKey = GlobalKey();
  final GlobalKey _allKey = GlobalKey();
  final Map<int, GlobalKey> _nodeKeys = {};

  @override
  void dispose() {
    _scroll?.dispose();
    super.dispose();
  }

  ScrollController _controllerFor(int index, double viewport) =>
      _scroll ??= ScrollController(
        initialScrollOffset:
            (index * SigJourneyNode.extent -
                    viewport / 2 +
                    SigJourneyNode.extent / 2)
                .clamp(0, double.infinity),
      );

  /// Claims [levels] in one command and one save. A single node that
  /// pays only coins flies them to the counter; anything more (Claim All,
  /// boosters, lives) gets one consolidated reveal of exactly what the
  /// save gained (Phase 18B).
  Future<void> _claim(List<int> levels) async {
    if (_busy || levels.isEmpty) return;
    _busy = true;
    try {
      final track = ref.read(journeyRewardsProvider);
      final before = ref.read(playerControllerProvider).value?.player;
      setState(() => _heldBalance = before?.wallet.balance);
      final fromKey = levels.length > 1 ? _allKey : _nodeKeys[levels.first];
      final from = fromKey == null ? null : SigRewardFlight.centreOf(fromKey);
      final outcome = await ref
          .read(playerControllerProvider.notifier)
          .command(
            (player, _, config, now) =>
                player.claimJourneyAll(levels, track, config, nowMs: now),
          );
      if (!mounted) return;
      final feedback = ref.read(feedbackProvider);
      if (outcome case PlayerUpdated(:final state) when before != null) {
        final delta = RewardDelta.between(before, state);
        final onlyCoins = delta.gains.every((l) => l is CoinsLine);
        if (levels.length == 1 && onlyCoins) {
          feedback.play(SigSound.coin);
          if (from != null && delta.coins > 0) {
            SigRewardFlight.coins(
              context,
              from: from,
              to: _coinKey,
              palette: SigNavigation.paletteOf(context),
            );
          }
          return;
        }
        feedback.play(SigSound.coin);
        await showRewardReveal(
          context,
          delta: delta,
          title: levels.length == 1
              ? 'REWARD CLAIMED'
              : '${levels.length} REWARDS CLAIMED',
          caption: levels.length == 1
              ? 'Journey Rewards · level ${levels.first}'
              : 'Journey Rewards · levels ${levels.first}–${levels.last}',
          intensity: levels.length >= 5
              ? RewardIntensity.major
              : RewardIntensity.standard,
          feedback: feedback,
          coinTarget: _coinKey,
          source: ArtAssets.badge('journey_pylon'),
        );
        return;
      }
      feedback.play(SigSound.invalid);
    } finally {
      _busy = false;
      if (mounted) setState(() => _heldBalance = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = SigNavigation.paletteOf(context);
    final progress = ref.watch(progressViewProvider);
    final player = ref.watch(playerControllerProvider).value?.player;
    final track = ref.watch(journeyRewardsProvider);
    return Scaffold(
      backgroundColor: p.backgroundTop,
      body: Stack(
        children: [
          Positioned.fill(child: SigBackdrop(palette: p)),
          if (progress != null && player != null)
            SafeArea(child: _body(context, p, progress, player, track)),
        ],
      ),
    );
  }

  Widget _body(
    BuildContext context,
    SignaturePalette p,
    ProgressView progress,
    PlayerState player,
    JourneyRewards track,
  ) {
    final nodes = progress.levels ~/ track.interval;
    final claimable = player.claimableJourney(track);
    final next = track.nodeFrom(progress.completedLevels + 1);
    final focus = claimable.isNotEmpty ? claimable.first : next;
    final focusIndex = (focus ~/ track.interval - 1).clamp(0, nodes - 1);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
          child: Row(
            children: [
              SigBackButton(
                palette: p,
                onTap: () => Navigator.of(context).maybePop(),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'JOURNEY REWARDS',
                    style: SigType.headline.copyWith(color: p.text),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              KeyedSubtree(
                key: _coinKey,
                child: SigRollingCoins(
                  palette: p,
                  amount: _heldBalance ?? player.wallet.balance,
                  size: 22,
                  delay: SigMotion.coinFlight * 0.6,
                ),
              ),
            ],
          ),
        ),
        _Summary(palette: p, progress: progress, track: track),
        Expanded(
          child: LayoutBuilder(
            builder: (context, box) => ListView.builder(
              controller: _controllerFor(focusIndex, box.maxHeight),
              reverse: true,
              itemExtent: SigJourneyNode.extent,
              itemCount: nodes,
              itemBuilder: (context, i) {
                final level = (i + 1) * track.interval;
                final node = track.at(level);
                if (node == null) return const SizedBox.shrink();
                final state = player.journeyNode(level, track);
                final child = SigJourneyNode(
                  key: ValueKey(level),
                  palette: p,
                  node: node,
                  state: state,
                  current: level == next,
                  lineBelowLit:
                      progress.isCompleted(level - 1) ||
                      level == track.interval,
                  lineAboveLit: progress.isCompleted(level),
                  onClaim: state == JourneyNodeState.claimable
                      ? () => unawaited(_claim([level]))
                      : null,
                );
                return state == JourneyNodeState.claimable
                    ? KeyedSubtree(
                        key: _nodeKeys.putIfAbsent(level, GlobalKey.new),
                        child: child,
                      )
                    : child;
              },
            ),
          ),
        ),
        if (claimable.length > 1)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
            child: SigButton(
              key: _allKey,
              palette: p,
              label: 'CLAIM ALL  ·  ${claimable.length} REWARDS',
              colour: p.success,
              onPressed: () => unawaited(_claim(claimable)),
            ),
          ),
      ],
    );
  }
}

/// Where the player stands: world, sector and the next major reward.
class _Summary extends StatelessWidget {
  const _Summary({
    required this.palette,
    required this.progress,
    required this.track,
  });

  final SignaturePalette palette;
  final ProgressView progress;
  final JourneyRewards track;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final current = progress.current;
    final world = CampaignStructure.worldOf(current);
    final worldFirst = CampaignStructure.firstOfWorld(world);
    var worldDone = 0;
    for (
      var l = worldFirst;
      l < worldFirst + CampaignStructure.levelsPerWorld;
      l++
    ) {
      if (l <= progress.levels && progress.isCompleted(l)) worldDone++;
    }
    final major = track.nextMajor(
      progress.completedLevels,
      last: progress.levels,
    );
    final majorText = switch (major) {
      null => 'EVERY MILESTONE REACHED',
      JourneyReward(:final device?, :final level) =>
        'NEXT · ${device.label.toUpperCase()} AT LEVEL $level',
      JourneyReward(:final tier, :final level) =>
        'NEXT · ${tier == JourneyTier.world ? 'WORLD' : 'SECTOR'} REWARD AT LEVEL $level',
    };
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      decoration: BoxDecoration(
        color: p.surface.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(SigRadii.button),
        border: Border.all(color: p.surfaceEdge),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'WORLD ${world + 1} · ${CampaignStructure.worldName(world).toUpperCase()}',
            style: SigType.label.copyWith(color: p.text),
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(SigRadii.chip),
            child: LinearProgressIndicator(
              value: worldDone / CampaignStructure.levelsPerWorld,
              minHeight: 8,
              color: p.energyOf(0),
              backgroundColor: p.tray,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '$worldDone / ${CampaignStructure.levelsPerWorld} LEVELS · '
            'SECTOR ${CampaignStructure.sectorInWorld(current) + 1} OF '
            '${CampaignStructure.sectorsPerWorld}',
            style: SigType.label.copyWith(color: p.textMuted, fontSize: 11),
          ),
          const SizedBox(height: 2),
          Text(
            majorText,
            style: SigType.label.copyWith(color: p.accent, fontSize: 11),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
