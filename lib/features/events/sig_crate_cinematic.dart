import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/app/theme/system_bars.dart';
import 'package:snap_circuit/features/events/crate_layers.dart';
import 'package:snap_circuit/features/events/sig_crate_layered.dart';
import 'package:snap_circuit/features/events/sig_event_icons.dart';
import 'package:snap_circuit/features/rewards/reward_art.dart';
import 'package:snap_circuit/features/rewards/sig_reward_backdrop.dart';
import 'package:snap_circuit/features/rewards/sig_reward_stage.dart';
import 'package:snap_circuit/game/events/energy_crate.dart';
import 'package:snap_circuit/game/progression/reward_delta.dart';
import 'package:snap_circuit/services/audio/sig_feedback.dart';
import 'package:snap_circuit/shared/signature/sig_button.dart';
import 'package:snap_circuit/shared/signature/sig_mascot.dart';

/// Shows the crate opening cinematic for a crate that is already paid
/// and saved (Phase 18B). Closing it at any moment loses nothing.
Future<void> showCrateCinematic(
  BuildContext context, {
  required CrateTier tier,
  required String title,
  required List<RewardLine> lines,
  SigFeedback feedback = const SigFeedbackSilent(),
}) => showGeneralDialog<void>(
  context: context,
  barrierDismissible: false,
  barrierColor: Colors.transparent,
  transitionDuration: SigMotion.panelIn,
  pageBuilder: (dialog, _, _) => SigCrateCinematic(
    tier: tier,
    title: title,
    lines: lines,
    feedback: feedback,
    onDone: () => Navigator.of(dialog).pop(),
  ),
  transitionBuilder: (_, a, _, child) =>
      FadeTransition(opacity: a, child: child),
);

/// The stages of the crate opening, in order.
enum CrateStage { entrance, ready, charging, unlocking, opening, reveal }

/// The Energy Crate opening (Phase 18B): the crate drops in and lands,
/// idles ready, charges (seam light, arcs, rattle), its latches release,
/// the lid lifts off the base, and the saved contents rise out of it.
/// Spark, Charge and Surge differ in colour, art and length
/// ([SigMotion.crateSpark] …). A tap skips to the reveal.
class SigCrateCinematic extends StatefulWidget {
  const SigCrateCinematic({
    required this.tier,
    required this.title,
    required this.lines,
    required this.onDone,
    this.feedback = const SigFeedbackSilent(),
    super.key,
  });

  final CrateTier tier;
  final String title;
  final List<RewardLine> lines;
  final SigFeedback feedback;
  final VoidCallback onDone;

  /// Charge → unlock → open for [tier].
  static Duration mainFor(CrateTier tier) => switch (tier) {
    CrateTier.spark => SigMotion.crateSpark,
    CrateTier.charge => SigMotion.crateCharge,
    CrateTier.surge => SigMotion.crateSurge,
  };

  /// The ready beat between landing and charging.
  static const Duration readyBeat = Duration(milliseconds: 350);

  /// Fractions of [mainFor] where unlocking and opening start.
  static const double unlockAt = 0.5;
  static const double openAt = 0.62;

  /// Everything before the reveal starts.
  static Duration leadIn(CrateTier tier) =>
      SigMotion.crateEntrance + readyBeat + mainFor(tier);

  @override
  State<SigCrateCinematic> createState() => _SigCrateCinematicState();
}

class _SigCrateCinematicState extends State<SigCrateCinematic>
    with TickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_onFrame);
  late final AnimationController _collect = AnimationController(
    vsync: this,
    duration: SigMotion.rewardCollect,
  );
  final Set<CrateStage> _cued = {};
  double _clock = 0;
  double _t = 0;
  double _skipTo = -1;
  int _announced = 0;
  bool _collecting = false;

  static double _s(Duration d) => d.inMicroseconds / 1e6;
  double get _entrance => _s(SigMotion.crateEntrance);
  double get _ready => _s(SigCrateCinematic.readyBeat);
  double get _main => _s(SigCrateCinematic.mainFor(widget.tier));
  double get _lead => _entrance + _ready + _main;
  double get _revealLength =>
      _s(SigRewardStage.revealFor(math.max(1, widget.lines.length)));

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (MediaQuery.disableAnimationsOf(context)) {
        _t = _lead + _revealLength;
        _cued.addAll(CrateStage.values);
        setState(() {});
      }
      unawaited(_ticker.start());
    });
  }

  @override
  void dispose() {
    _ticker.dispose();
    _collect.dispose();
    super.dispose();
  }

  CrateStage get stage {
    if (_t < _entrance) return CrateStage.entrance;
    if (_t < _entrance + _ready) return CrateStage.ready;
    final k = _mainK;
    if (k < SigCrateCinematic.unlockAt) return CrateStage.charging;
    if (k < SigCrateCinematic.openAt) return CrateStage.unlocking;
    if (k < 1) return CrateStage.opening;
    return CrateStage.reveal;
  }

  double get _mainK => ((_t - _entrance - _ready) / _main).clamp(0.0, 1.0);
  double get _reveal => ((_t - _lead) / _revealLength).clamp(0.0, 1.0);

  void _onFrame(Duration now) {
    final seconds = now.inMicroseconds / 1e6;
    final dt = math.min(seconds - _clock, 0.1);
    _clock = seconds;
    if (_skipTo >= 0) {
      _t = math.max(_t, _skipTo);
      _skipTo = -1;
    } else if (_t < _lead + _revealLength) {
      _t += dt;
    }
    _cue();
    setState(() {});
  }

  void _cue() {
    final s = stage;
    void once(CrateStage at, SigSound sound) {
      if (s.index >= at.index && _cued.add(at)) widget.feedback.play(sound);
    }

    once(CrateStage.ready, SigSound.crateLand);
    once(CrateStage.charging, SigSound.crateCharge);
    once(CrateStage.unlocking, SigSound.lockRelease);
    once(CrateStage.opening, SigSound.crateOpen);
    final n = widget.lines.length;
    while (s == CrateStage.reveal &&
        _announced < n &&
        SigRewardStage.itemProgress(_reveal, _announced, n) > 0) {
      _announced++;
      widget.feedback.play(SigSound.rewardReveal);
    }
  }

  Future<void> _tap() async {
    if (_reveal < 1) {
      // Skip: the open crate and settled contents, without the cues
      // already passed replaying.
      _cued.addAll(CrateStage.values);
      _announced = widget.lines.length;
      _skipTo = _lead + _revealLength;
      return;
    }
    if (_collecting) return;
    _collecting = true;
    widget.feedback.play(SigSound.collect);
    if (MediaQuery.disableAnimationsOf(context)) {
      widget.onDone();
      return;
    }
    await _collect.forward();
    if (mounted) widget.onDone();
  }

  @override
  Widget build(BuildContext context) {
    const p = SignaturePalette.darkMode;
    final colour = SigEventIcons.tierColour(widget.tier, p);
    return SigSystemBarsRegion(
      dark: true,
      child: PopScope(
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
              animation: _collect,
              builder: (context, _) => Stack(
                children: [
                  Positioned.fill(
                    child: SigRewardBackdrop(
                      strength: 1 - _collect.value,
                      time: _clock,
                      focus: const Alignment(0, 0.05),
                      rays: stage.index >= CrateStage.opening.index,
                      gold: widget.tier == CrateTier.surge,
                    ),
                  ),
                  SafeArea(child: _layout(p, colour)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _layout(SignaturePalette p, Color colour) {
    final s = stage;
    final revealed = s == CrateStage.reveal;
    final settled = _reveal >= 1 && !_collecting;
    final fade = 1 - _collect.value;
    return LayoutBuilder(
      builder: (context, box) {
        final crateW = math.min(220.0, box.maxWidth * 0.56);
        return Column(
          children: [
            const SizedBox(height: 18),
            Opacity(
              opacity: fade,
              child: Text(
                widget.title,
                style: SigType.headline.copyWith(color: p.text, fontSize: 28),
              ),
            ),
            Expanded(
              child: Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  Align(
                    alignment: const Alignment(0, 0.55),
                    child: Opacity(
                      opacity: fade * (revealed ? 1 - 0.35 * _reveal : 1),
                      child: _crate(crateW, colour),
                    ),
                  ),
                  if (revealed)
                    Align(
                      alignment: const Alignment(0, -0.45),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: SigRewardStage(
                          palette: p,
                          lines: widget.lines,
                          reveal: _reveal,
                          collect: _collect.value,
                          intensity: widget.tier == CrateTier.spark
                              ? RewardIntensity.standard
                              : RewardIntensity.major,
                          time: _clock,
                        ),
                      ),
                    ),
                  Positioned(
                    left: 8,
                    bottom: 0,
                    child: Opacity(
                      opacity: fade,
                      child: ExcludeSemantics(
                        child: SigMascot(
                          height: 88,
                          still: MediaQuery.disableAnimationsOf(context),
                          pose: s.index >= CrateStage.opening.index
                              ? MascotPose.cheer
                              : MascotPose.point,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: AnimatedOpacity(
                opacity: settled ? 1 : 0,
                duration: SigMotion.panelIn,
                child: SigButton(
                  palette: p,
                  label: 'COLLECT',
                  colour: p.success,
                  onPressed: settled ? () => unawaited(_tap()) : null,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _crate(double width, Color colour) {
    final l = CrateLayers.of(widget.tier);
    final k = _mainK;
    final charge = (k / SigCrateCinematic.unlockAt).clamp(0.0, 1.0);
    final unlock =
        ((k - SigCrateCinematic.unlockAt) /
                (SigCrateCinematic.openAt - SigCrateCinematic.unlockAt))
            .clamp(0.0, 1.0);
    final open =
        ((k - SigCrateCinematic.openAt) / (1 - SigCrateCinematic.openAt)).clamp(
          0.0,
          1.0,
        );
    // Entrance: falls in, lands with a squash that springs back.
    final fall = (_t / _entrance).clamp(0.0, 1.0);
    final drop = (1 - Curves.easeInCubic.transform(fall)) * 420;
    final sinceLand = _t - _entrance;
    final squash = sinceLand < 0
        ? 0.0
        : math.exp(-sinceLand * 9) * math.cos(sinceLand * 26);
    final shake = charge > 0 && open == 0
        ? math.sin(_clock * 70) * 0.035 * charge * (1 - unlock)
        : 0.0;
    final jolt = unlock > 0 && unlock < 1 ? math.sin(unlock * math.pi) : 0.0;
    return Transform.translate(
      offset: Offset(0, -drop),
      child: SigCrateLayered(
        layers: l,
        width: width,
        colour: colour,
        hot: SignaturePalette.darkMode.core,
        seam: math.max(charge * charge, jolt),
        arcs: open > 0 ? 0 : charge,
        open: open == 0 ? jolt * 0.04 : open,
        light: _t >= _lead ? 1 : open,
        squash: squash,
        rattle: shake,
        time: _clock,
      ),
    );
  }
}
