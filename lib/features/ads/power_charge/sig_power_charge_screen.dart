import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/system_bars.dart';
import 'package:snap_circuit/features/ads/power_charge/power_charge_painter.dart';
import 'package:snap_circuit/features/ads/power_charge/power_charge_phase.dart';
import 'package:snap_circuit/features/ads/power_charge/sig_power_charge_chrome.dart';
import 'package:snap_circuit/features/rewards/scene_frame.dart';
import 'package:snap_circuit/features/rewards/sig_scene_coin_meter.dart';
import 'package:snap_circuit/game/ads/power_charge.dart';
import 'package:snap_circuit/game/economy/daily_reward.dart';
import 'package:snap_circuit/services/audio/sig_feedback.dart';
import 'package:snap_circuit/shared/signature/sig_ohmi_actor.dart';

/// Requests one video; [report] moves the screen to `showing` and
/// `rewardPending` as the provider progresses.
typedef PowerChargeWatcher = Future<PowerChargeWatch> Function(
  void Function(PowerChargePhase) report,
);

/// POWER CHARGE (Phase 18E, owner brief §10, D-094): Ohmi's generator
/// lab with three charge chambers. Each video the player chooses to
/// watch to the end charges the next chamber: energy rises in the glass,
/// runs up its cable into the core, the milestone lights and its rewards
/// fly to the coin meter. The next video never starts by itself.
class SigPowerChargeScreen extends StatefulWidget {
  const SigPowerChargeScreen({
    required this.config,
    required this.charged,
    required this.coins,
    required this.untilReset,
    required this.onWatch,
    required this.onClose,
    this.feedback,
    this.simulated = false,
    super.key,
  });

  final PowerChargeConfig config;

  /// Chambers charged today, from the save (live).
  final int charged;

  /// The coin balance (live).
  final int coins;
  final Duration Function() untilReset;
  final PowerChargeWatcher onWatch;
  final VoidCallback onClose;
  final SigFeedback? feedback;
  final bool simulated;

  /// How long one chamber's charge sequence runs (reduced motion: short).
  static const Duration charge = Duration(milliseconds: 2600);
  static const Duration chargeStill = Duration(milliseconds: 500);
  static const Duration surge = Duration(milliseconds: 1400);

  @override
  State<SigPowerChargeScreen> createState() => _SigPowerChargeScreenState();
}

class _SigPowerChargeScreenState extends State<SigPowerChargeScreen>
    with TickerProviderStateMixin {
  late final AnimationController _charge = AnimationController(
    vsync: this,
    duration: SigPowerChargeScreen.charge,
  );
  late final AnimationController _surge = AnimationController(
    vsync: this,
    duration: SigPowerChargeScreen.surge,
  );
  late final Ticker _ticker = createTicker(_tick);
  Timer? _countdown;

  late int _shown = widget.charged.clamp(0, widget.config.chambers);
  late int _coins = widget.coins;
  int? _charging;
  bool _requesting = false;
  double _clock = 0;
  bool _milestoneSounded = false;
  late PowerChargePhase _phase = _resting();

  bool get _still => MediaQuery.disableAnimationsOf(context);

  PowerChargePhase _resting() => _shown >= widget.config.chambers
      ? PowerChargePhase.complete
      : PowerChargePhase.ready;

  @override
  void initState() {
    super.initState();
    _charge.addListener(_onCharge);
    _countdown = Timer.periodic(const Duration(seconds: 1), (_) => _second());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final animate = !_still;
    if (animate && !_ticker.isActive) unawaited(_ticker.start());
    if (!animate && _ticker.isActive) _ticker.stop();
  }

  @override
  void didUpdateWidget(SigPowerChargeScreen old) {
    super.didUpdateWidget(old);
    if (_phase.busy) return;
    // A new day (or a save restored elsewhere): follow the save.
    final charged = widget.charged.clamp(0, widget.config.chambers);
    if (charged != _shown) {
      _shown = charged;
      _phase = _resting();
    }
    _coins = widget.coins;
  }

  @override
  void dispose() {
    _countdown?.cancel();
    _ticker.dispose();
    _charge.dispose();
    _surge.dispose();
    super.dispose();
  }

  void _tick(Duration elapsed) =>
      setState(() => _clock = elapsed.inMicroseconds / 1e6);

  void _second() {
    if (!mounted) return;
    setState(() {});
  }

  Future<void> _watch() async {
    if (_requesting || !_phase.canWatch || _shown >= widget.config.chambers) {
      return;
    }
    _requesting = true;
    widget.feedback?.play(SigSound.ui);
    setState(() => _phase = PowerChargePhase.loading);
    try {
      final result = await widget.onWatch((phase) {
        if (mounted) setState(() => _phase = phase);
      });
      if (!mounted) return;
      if (result != PowerChargeWatch.rewarded) {
        widget.feedback?.play(SigSound.invalid);
        setState(() => _phase = result.phase);
        return;
      }
      await _runCharge();
    } finally {
      _requesting = false;
    }
  }

  /// The charge sequence for the chamber just paid for.
  Future<void> _runCharge() async {
    final index = _shown;
    setState(() {
      _phase = PowerChargePhase.charging;
      _charging = index;
      _milestoneSounded = false;
    });
    widget.feedback?.play(SigSound.chargeFill);
    _charge.duration = _still
        ? SigPowerChargeScreen.chargeStill
        : SigPowerChargeScreen.charge;
    await _charge.forward(from: 0);
    if (!mounted) return;
    final last = index + 1 >= widget.config.chambers;
    setState(() {
      _shown = index + 1;
      _charging = null;
      _coins = widget.coins;
      _phase = last ? PowerChargePhase.complete : PowerChargePhase.ready;
    });
    widget.feedback?.play(SigSound.coin);
    if (last) {
      widget.feedback?.play(SigSound.chargeComplete);
      if (!_still) unawaited(_surge.forward(from: 0));
    }
  }

  void _onCharge() {
    // With reduced motion the scene clock is stopped: redraw from here.
    if (!_ticker.isActive) setState(() {});
    if (!_milestoneSounded && _charge.value >= 0.72) {
      _milestoneSounded = true;
      widget.feedback?.play(SigSound.chargeMilestone);
    }
  }

  // The charge timeline: fill 0–0.45, current 0.4–0.7, light 0.68–0.8,
  // reward flight 0.75–1.
  static double _span(double k, double a, double b) =>
      ((k - a) / (b - a)).clamp(0.0, 1.0);

  OhmiAct get _act => switch (_phase) {
    PowerChargePhase.ready => OhmiAct.encourage,
    PowerChargePhase.loading ||
    PowerChargePhase.showing ||
    PowerChargePhase.rewardPending => OhmiAct.watch,
    PowerChargePhase.charging =>
      _charge.value < 0.7
          ? OhmiAct.operate
          : (_charging == widget.config.chambers - 1
                ? OhmiAct.celebrate
                : OhmiAct.cheer),
    PowerChargePhase.complete => OhmiAct.proud,
    PowerChargePhase.unavailable ||
    PowerChargePhase.offline ||
    PowerChargePhase.failed => OhmiAct.worried,
    PowerChargePhase.interrupted || PowerChargePhase.cancelled => OhmiAct.think,
  };

  /// Where the scene art goes: the core and chambers fit between the
  /// heading and the controls, and the art always covers the width.
  Rect _artRect(Size size, EdgeInsets pad) {
    const aspect = SceneFixtures.portraitAspect;
    final top = pad.top + 112;
    final bottom = size.height - pad.bottom - 232;
    final fitted = (bottom - top) / (PowerChargeFixtures.floor + 0.02);
    final h = math.max(size.width / aspect, fitted);
    return Rect.fromLTWH(
      (size.width - h * aspect) / 2,
      top - h * 0.01,
      h * aspect,
      h,
    );
  }

  @override
  Widget build(BuildContext context) {
    const p = SignaturePalette.darkMode;
    final still = _still;
    final k = _charge.value;
    final next = _shown < widget.config.chambers ? _shown : null;
    return SigSystemBarsRegion(
      dark: true,
      child: Material(
        color: p.backgroundTop,
        child: LayoutBuilder(
          builder: (context, box) {
            final size = box.biggest;
            final pad = MediaQuery.paddingOf(context);
            final rect = _artRect(size, pad);
            final f = SceneFrame.fromRect(rect);
            final ohmi = math.min(140.0, size.width * 0.3);
            final floor = f.at(0, PowerChargeFixtures.floor).dy;
            return Stack(
              children: [
                Positioned.fill(
                  child: SceneBackdrop(
                    scene: 'power_charge_lab',
                    placed: rect,
                    top: 0.7,
                    bottom: 0.85,
                  ),
                ),
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: PowerChargePainter(
                        frame: f,
                        energy: p.energyOf(0),
                        gold: p.gold,
                        charged: _shown,
                        charging: _charging,
                        fill: _span(k, 0, 0.45),
                        current: _span(k, 0.4, 0.7),
                        lightUp: _span(k, 0.68, 0.8),
                        surge: _surge.value,
                        time: _clock,
                        still: still,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: -ohmi * 0.22,
                  top:
                      math.min(floor, size.height - pad.bottom - 232) -
                      ohmi * 0.9,
                  child: IgnorePointer(
                    child: SigOhmiActor(
                      act: _act,
                      height: ohmi,
                      time: _clock,
                      still: still,
                    ),
                  ),
                ),
                if (_charging case final i? when k > 0.75)
                  _flight(f, size, pad, i, _span(k, 0.75, 1)),
                SigPowerChargeChrome(
                  phase: _phase,
                  milestones: widget.config.milestones,
                  shown: _shown,
                  next: next,
                  meter: SigSceneCoinMeter(amount: _coins, palette: p),
                  untilReset: widget.untilReset(),
                  simulated: widget.simulated,
                  onWatch: () => unawaited(_watch()),
                  onClose: widget.onClose,
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  /// The chamber's rewards flying from its base light to the coin meter.
  Widget _flight(SceneFrame f, Size size, EdgeInsets pad, int i, double t) {
    final from = f.at(
      PowerChargeFixtures.chambers[i],
      PowerChargeFixtures.baseLight,
    );
    final to = Offset(size.width - 56, pad.top + 30);
    final arc =
        Offset.lerp(from, to, Curves.easeInCubic.transform(t))! +
        Offset(0, -60 * math.sin(t * math.pi));
    final rewards = widget.config.milestones[i];
    final art = switch (rewards.first) {
      DailyCoins() => 'coin',
      DailyBooster(:final booster) => 'booster_${booster.name}',
    };
    const s = 40.0;
    return Positioned(
      left: arc.dx - s / 2,
      top: arc.dy - s / 2,
      child: IgnorePointer(
        child: Opacity(
          opacity: (1 - t * 0.4).clamp(0, 1),
          child: Image(
            image: ResizeImage(AssetImage(ArtAssets.reward(art)), width: 96),
            width: s * (1 - 0.35 * t),
            height: s * (1 - 0.35 * t),
          ),
        ),
      ),
    );
  }
}
