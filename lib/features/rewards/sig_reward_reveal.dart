import 'dart:async';

import 'package:flutter/material.dart';
import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/app/shell/sig_navigation.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/app/theme/system_bars.dart';
import 'package:snap_circuit/features/rewards/reward_art.dart';
import 'package:snap_circuit/features/rewards/sig_reward_backdrop.dart';
import 'package:snap_circuit/features/rewards/sig_reward_stage.dart';
import 'package:snap_circuit/game/progression/reward_delta.dart';
import 'package:snap_circuit/services/audio/sig_feedback.dart';
import 'package:snap_circuit/shared/signature/sig_mascot.dart';
import 'package:snap_circuit/shared/signature/sig_ohmi_actor.dart';
import 'package:snap_circuit/shared/signature/sig_reward_flight.dart';
import 'package:snap_circuit/shared/signature/sig_victory_header.dart';
import 'package:snap_circuit/shared/signature/sig_widgets.dart';

/// Shows what a grant actually saved (Phase 18B shared reward system):
/// one consolidated, skippable reveal for any number of items, then a
/// collection that flies coins to [coinTarget] when given. The grant is
/// already saved; nothing here changes the player's state, and closing
/// at any moment (back, kill) loses nothing.
Future<void> showRewardReveal(
  BuildContext context, {
  required RewardDelta delta,
  required String title,
  RewardIntensity intensity = RewardIntensity.standard,
  String? caption,
  SigFeedback feedback = const SigFeedbackSilent(),
  GlobalKey? coinTarget,
  SignaturePalette? palette,
  Duration? autoCollect,
  String? source,
}) async {
  final lines = delta.gains;
  if (lines.isEmpty) return;
  final p = palette ?? SigNavigation.paletteOf(context);
  await showGeneralDialog<void>(
    context: context,
    barrierDismissible: false,
    barrierColor: Colors.transparent,
    transitionDuration: SigMotion.panelIn,
    pageBuilder: (context, _, _) => SigRewardReveal(
      palette: p,
      lines: lines,
      title: title,
      caption: caption,
      intensity: intensity,
      feedback: feedback,
      coinTarget: coinTarget,
      autoCollect: autoCollect,
      source: source,
      onDone: () => Navigator.of(context).pop(),
    ),
    transitionBuilder: (context, a, _, child) =>
        FadeTransition(opacity: a, child: child),
  );
}

class SigRewardReveal extends StatefulWidget {
  const SigRewardReveal({
    required this.palette,
    required this.lines,
    required this.title,
    required this.onDone,
    this.caption,
    this.intensity = RewardIntensity.standard,
    this.feedback = const SigFeedbackSilent(),
    this.coinTarget,
    this.autoCollect,
    this.source,
    super.key,
  });

  /// Art of where the rewards come from (the Journey pylon), shown lit
  /// on its base with Ohmi beside it, larger than the usual cheer.
  final String? source;

  final SignaturePalette palette;
  final List<RewardLine> lines;
  final String title;
  final String? caption;
  final RewardIntensity intensity;
  final SigFeedback feedback;
  final GlobalKey? coinTarget;
  final VoidCallback onDone;

  /// Collects by itself this long after opening (short celebrations such
  /// as a purchase); a tap still collects sooner.
  final Duration? autoCollect;

  @override
  State<SigRewardReveal> createState() => _SigRewardRevealState();
}

class _SigRewardRevealState extends State<SigRewardReveal>
    with TickerProviderStateMixin {
  late final AnimationController _reveal = AnimationController(
    vsync: this,
    duration: SigRewardStage.revealFor(widget.lines.length),
  );
  late final AnimationController _collect = AnimationController(
    vsync: this,
    duration: SigMotion.rewardCollect,
  );
  late final AnimationController _ambient = AnimationController(
    vsync: this,
    duration: const Duration(minutes: 1),
  );
  final GlobalKey _stageKey = GlobalKey();
  int _announced = 0;
  bool _collecting = false;
  Timer? _auto;

  @override
  void initState() {
    super.initState();
    _reveal.addListener(_announce);
    if (widget.autoCollect case final after?) {
      _auto = Timer(after, () {
        if (!mounted) return;
        _reveal.value = 1;
        unawaited(_tap());
      });
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (MediaQuery.disableAnimationsOf(context)) {
        _reveal.value = 1;
      } else {
        unawaited(_reveal.forward());
        unawaited(_ambient.repeat());
      }
    });
  }

  /// One reveal sound per item, on its beat.
  void _announce() {
    final n = widget.lines.length;
    while (_announced < n &&
        SigRewardStage.itemProgress(_reveal.value, _announced, n) > 0) {
      _announced++;
      widget.feedback.play(SigSound.rewardReveal);
    }
  }

  @override
  void dispose() {
    _auto?.cancel();
    _reveal.dispose();
    _collect.dispose();
    _ambient.dispose();
    super.dispose();
  }

  Future<void> _tap() async {
    if (_reveal.value < 1) {
      _reveal.value = 1; // Skip to the settled reveal.
      return;
    }
    if (_collecting) return;
    _collecting = true;
    widget.feedback.play(SigSound.collect);
    final target = widget.coinTarget;
    final hasCoins = widget.lines.any((l) => l is CoinsLine);
    final from = SigRewardFlight.centreOf(_stageKey);
    if (target != null && hasCoins && from != null) {
      SigRewardFlight.coins(
        context,
        from: from,
        to: target,
        palette: widget.palette,
      );
    }
    if (MediaQuery.disableAnimationsOf(context)) {
      widget.onDone();
      return;
    }
    await _collect.forward();
    if (mounted) widget.onDone();
  }

  @override
  Widget build(BuildContext context) {
    final major = widget.intensity.ohmi;
    return SigSystemBarsRegion(
      dark: true,
      child: PopScope(
        // Back collects (the grant is saved either way).
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) unawaited(_tap());
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => unawaited(_tap()),
          child: Material(
            type: MaterialType.transparency,
            child: AnimatedBuilder(
              animation: Listenable.merge([_reveal, _collect, _ambient]),
              builder: (context, _) => Stack(
                children: [
                  Positioned.fill(
                    child: SigRewardBackdrop(
                      strength: 1 - _collect.value,
                      time: _ambient.value * 60,
                      rays: widget.intensity.rays,
                      gold: widget.intensity == RewardIntensity.milestone,
                    ),
                  ),
                  SafeArea(child: _layout(SignaturePalette.darkMode, major)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _layout(SignaturePalette p, bool major) {
    final t = _reveal.value;
    final time = _ambient.value * 60;
    final settled = t >= 1 && !_collecting;
    final fade = 1 - _collect.value;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Column(
        children: [
          const Spacer(),
          Opacity(
            opacity: fade,
            child: SigVictoryRibbon(
              art: widget.intensity == RewardIntensity.milestone
                  ? ArtAssets.reward('ribbon_hard')
                  : ArtAssets.reward('ribbon'),
              title: widget.title,
              width: 280,
            ),
          ),
          if (widget.caption case final caption?)
            Opacity(
              opacity: fade,
              child: Text(
                caption,
                textAlign: TextAlign.center,
                style: SigType.body.copyWith(color: p.textOnTray),
              ),
            ),
          const SizedBox(height: 18),
          KeyedSubtree(
            key: _stageKey,
            child: SigRewardStage(
              palette: p,
              lines: widget.lines,
              reveal: t,
              collect: _collect.value,
              intensity: widget.intensity,
              time: time,
            ),
          ),
          const SizedBox(height: 12),
          if (widget.source case final art?)
            Opacity(
              opacity: fade,
              child: ExcludeSemantics(
                child: _Source(
                  art: art,
                  lit: t,
                  time: time,
                  still: MediaQuery.disableAnimationsOf(context),
                ),
              ),
            )
          else if (major)
            Opacity(
              opacity: fade,
              child: ExcludeSemantics(
                child: SigMascot(
                  height: 92,
                  pose: MascotPose.cheer,
                  still: MediaQuery.disableAnimationsOf(context),
                ),
              ),
            ),
          const Spacer(),
          AnimatedOpacity(
            opacity: settled ? 1 : 0,
            duration: SigMotion.panelIn,
            child: SigButton(
              palette: p,
              label: 'COLLECT',
              colour: p.success,
              onPressed: settled ? () => unawaited(_tap()) : null,
            ),
          ),
        ],
      ),
    );
  }
}

/// The rewards' source on a glowing base, with Ohmi presenting it.
class _Source extends StatelessWidget {
  const _Source({
    required this.art,
    required this.lit,
    required this.time,
    required this.still,
  });

  final String art;
  final double lit;
  final double time;
  final bool still;

  @override
  Widget build(BuildContext context) {
    const p = SignaturePalette.darkMode;
    // Short screens keep room for the rewards and COLLECT.
    final h = MediaQuery.sizeOf(context).height < 640 ? 60.0 : 124.0;
    return SizedBox(
      height: h + 8,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          SigOhmiActor(
            act: lit < 1 ? OhmiAct.present : OhmiAct.celebrate,
            height: h,
            time: time,
            look: const Offset(0.9, -0.2),
            still: still,
          ),
          const SizedBox(width: 8),
          Stack(
            alignment: Alignment.bottomCenter,
            children: [
              Container(
                width: h,
                height: h * 0.22,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.all(
                    Radius.elliptical(h / 2, h * 0.11),
                  ),
                  gradient: RadialGradient(
                    colors: [
                      p.energyOf(0).withValues(alpha: 0.6 * lit),
                      p.energyOf(0).withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
              Image(
                image: ResizeImage(AssetImage(art), width: 384),
                height: h,
                filterQuality: FilterQuality.medium,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
