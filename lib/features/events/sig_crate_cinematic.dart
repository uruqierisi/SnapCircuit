import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/app/theme/system_bars.dart';
import 'package:snap_circuit/features/events/crate_bay_painter.dart';
import 'package:snap_circuit/features/events/crate_layers.dart';
import 'package:snap_circuit/features/events/crate_motion.dart';
import 'package:snap_circuit/features/events/sig_crate_layered.dart';
import 'package:snap_circuit/features/events/sig_event_icons.dart';
import 'package:snap_circuit/features/rewards/scene_frame.dart';
import 'package:snap_circuit/features/rewards/sig_reward_fan.dart';
import 'package:snap_circuit/features/rewards/sig_reward_stage.dart';
import 'package:snap_circuit/game/events/energy_crate.dart';
import 'package:snap_circuit/game/progression/reward_delta.dart';
import 'package:snap_circuit/services/audio/sig_feedback.dart';
import 'package:snap_circuit/shared/signature/sig_button.dart';
import 'package:snap_circuit/shared/signature/sig_cinematic_transition.dart';
import 'package:snap_circuit/shared/signature/sig_ohmi_actor.dart';

/// The crate opening for a crate already paid and saved (Phase 18B).
Future<void> showCrateCinematic(
  BuildContext context, {
  required CrateTier tier,
  required String title,
  required List<RewardLine> lines,
  SigFeedback feedback = const SigFeedbackSilent(),
}) => SigCinematicTransition.show<void>(
  context,
  opaque: true, // Full screen; closing it at any moment loses nothing.
  builder: (dialog) => SigCrateCinematic(
    tier: tier,
    title: title,
    lines: lines,
    feedback: feedback,
    onDone: () => Navigator.of(dialog).pop(),
  ),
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

  /// Ticker time of the last accepted tap (the cinematic's start counts).
  double _tapAt = 0;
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
        SigRewardFan.itemK(_reveal, _announced, n) > 0) {
      _announced++;
      widget.feedback.play(SigSound.rewardReveal);
    }
  }

  Future<void> _tap() async {
    // Taps too soon after the cinematic appears or after a skip belong to
    // the gesture that opened or skipped it.
    if (_clock - _tapAt < _s(SigMotion.revealTapGuard)) return;
    _tapAt = _clock;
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
            color: p.backgroundTop,
            child: AnimatedBuilder(
              animation: _collect,
              builder: (context, _) => LayoutBuilder(
                builder: (context, box) => _scene(p, colour, box.biggest),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Light and kick of the lid burst, by tier.
  double get _power => switch (widget.tier) {
    CrateTier.spark => 0.55,
    CrateTier.charge => 0.8,
    CrateTier.surge => 1.0,
  };

  double get _openStart =>
      _entrance + _ready + _main * SigCrateCinematic.openAt;

  /// The bay is shown larger, top-anchored, so the platform sits in the
  /// lower half and the empty floor is cropped.
  static const double _zoom = 1.16;

  OhmiAct get _act => switch (stage) {
    CrateStage.entrance || CrateStage.ready => OhmiAct.watch,
    CrateStage.charging => OhmiAct.operate,
    CrateStage.unlocking => OhmiAct.watch,
    CrateStage.opening || CrateStage.reveal =>
      widget.tier == CrateTier.surge ? OhmiAct.celebrate : OhmiAct.cheer,
  };

  Widget _scene(SignaturePalette p, Color colour, Size size) {
    final f = SceneFrame(size, zoom: _zoom);
    final still = MediaQuery.disableAnimationsOf(context);
    final pad = MediaQuery.paddingOf(context);
    final settled = _reveal >= 1 && !_collecting;
    final fade = 1 - _collect.value;
    final platform = f.point(SceneFixtures.bayPlatform);
    final crateW = math.min(
      f.w(SceneFixtures.bayPlatformWidth) * 0.56,
      size.width * 0.52,
    );
    final l = CrateLayers.of(widget.tier);
    final crateH = SigCrateLayered.heightFor(l, crateW);
    final mouth = Offset(
      platform.dx,
      platform.dy - crateW * l.baseAspect + crateW * l.mouth,
    );
    final burst = ((_t - _openStart) / 0.7).clamp(0.0, 1.0);
    final kick = widget.tier == CrateTier.surge && burst > 0 && burst < 0.3
        ? math.sin(burst * 60) * 3 * (1 - burst / 0.3)
        : 0.0;
    final k = _mainK;
    final titleBottom = pad.top + 86;
    final ohmi = math.min(160.0, size.width * 0.38);
    return Transform.translate(
      offset: Offset(kick, 0),
      child: Stack(
        children: [
          const Positioned.fill(
            child: SceneBackdrop(scene: 'crate_bay', zoom: _zoom),
          ),
          Positioned.fill(
            child: CustomPaint(
              painter: CrateBayPainter(
                frame: f,
                colour: colour,
                crateWidth: crateW,
                landed: (_t / _entrance).clamp(0.0, 1.0),
                charge: (k / SigCrateCinematic.unlockAt).clamp(0.0, 1.0),
                unlock: stage == CrateStage.unlocking ? 1 : 0,
                open: _t >= _openStart ? 1 : 0,
                burst: burst,
                power: _power,
                time: _clock,
              ),
            ),
          ),
          Positioned(
            left: platform.dx - crateW / 2,
            top: platform.dy - crateH + crateW * 0.02,
            child: Opacity(opacity: fade, child: _crate(crateW, colour)),
          ),
          Positioned(
            left: -ohmi * 0.05,
            top: f.at(0, 0.64).dy - ohmi * 0.92,
            child: Opacity(
              opacity: fade,
              child: ExcludeSemantics(
                child: SigOhmiActor(
                  act: _act,
                  height: ohmi,
                  time: _clock,
                  look: stage == CrateStage.reveal
                      ? const Offset(0.6, -0.9)
                      : const Offset(0.9, 0.1),
                  still: still,
                ),
              ),
            ),
          ),
          if (stage == CrateStage.reveal)
            Positioned.fill(
              child: SigRewardFan(
                lines: widget.lines,
                origin: mouth,
                area: Rect.fromLTRB(
                  16,
                  titleBottom,
                  size.width - 16,
                  math.max(titleBottom + 120, mouth.dy - crateW * 0.55),
                ),
                k: _reveal,
                gone: _collect.value,
                time: _clock,
                accent: colour,
              ),
            ),
          Positioned(
            left: 0,
            right: 0,
            top: pad.top + 18,
            child: Opacity(
              opacity: fade,
              child: Column(
                children: [
                  Text(
                    'ENERGY CRATE',
                    style: SigType.label.copyWith(
                      color: colour,
                      letterSpacing: 2,
                    ),
                  ),
                  Text(
                    widget.title,
                    style: SigType.headline.copyWith(
                      color: p.text,
                      fontSize: 30,
                      shadows: [Shadow(color: colour, blurRadius: 14)],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            left: 20,
            right: 20,
            bottom: pad.bottom + 16,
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
      ),
    );
  }

  Widget _crate(double width, Color colour) => CrateMotion.build(
    tier: widget.tier,
    width: width,
    colour: colour,
    t: _t,
    entrance: _entrance,
    k: _mainK,
    lead: _lead,
    clock: _clock,
  );
}
