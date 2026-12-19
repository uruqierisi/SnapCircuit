import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/app/theme/system_bars.dart';
import 'package:snap_circuit/features/rewards/scene_frame.dart';
import 'package:snap_circuit/features/rewards/sig_scene_coin_meter.dart';
import 'package:snap_circuit/features/spin/sig_spin_chrome.dart';
import 'package:snap_circuit/features/spin/sig_spin_machine.dart';
import 'package:snap_circuit/features/spin/sig_spin_motion.dart';
import 'package:snap_circuit/features/spin/sig_spin_prize.dart';
import 'package:snap_circuit/features/spin/sig_spin_scene.dart';
import 'package:snap_circuit/game/economy/power_spin.dart';
import 'package:snap_circuit/game/progression/reward_delta.dart';
import 'package:snap_circuit/services/audio/sig_feedback.dart';
import 'package:snap_circuit/shared/signature/sig_ohmi_actor.dart';
import 'package:snap_circuit/shared/signature/sig_reward_flight.dart';

/// What a spin saved: the section it landed on and what it paid.
typedef SpinDraw = ({int section, List<RewardLine> lines});

/// The Power Spin Generator (Phase 18C): a full-screen chamber in Ohmi's
/// lab. SPIN asks [onSpin] to draw, pay and save the outcome first; only
/// then does the machine run, to the saved section. Ohmi starts the
/// generator, energy climbs the conduits, the rotor accelerates, runs and
/// slows with a tick per spoke, settles, the winning face lights and the
/// prize is drawn out onto the plinth with the exact payout.
///
/// The balance shown here is a presentation snapshot: it stays at
/// [coins] (the balance before the spin) until COLLECT flies the coins
/// into it, although the win was saved before the wheel moved.
class SigSpinGenerator extends StatefulWidget {
  const SigSpinGenerator({
    required this.wheel,
    required this.canSpin,
    required this.lastSection,
    required this.untilNext,
    required this.onSpin,
    required this.onClose,
    required this.coins,
    this.feedback = const SigFeedbackSilent(),
    super.key,
  });

  final PowerSpinConfig wheel;
  final bool canSpin;
  final int? lastSection;
  final Duration Function() untilNext;
  final Future<SpinDraw?> Function() onSpin;
  final VoidCallback onClose;

  /// The balance when the generator opened (shown until collection).
  final int coins;
  final SigFeedback feedback;

  /// Charge to settle (owner target: 3.5–5 s).
  static Duration get spinTime =>
      SigMotion.spinCharge + SigMotion.spinTurn + SigMotion.spinSettle;

  /// Charge to the prize on the plinth.
  static Duration get showTime =>
      spinTime + SigMotion.spinHighlight + SigMotion.spinExtract;

  @override
  State<SigSpinGenerator> createState() => _SigSpinGeneratorState();
}

class _SigSpinGeneratorState extends State<SigSpinGenerator>
    with SingleTickerProviderStateMixin {
  late final SpinRun _run = SpinRun(
    sections: widget.wheel.sections.length,
    canSpin: widget.canSpin,
    lastSection: widget.lastSection,
  );
  late final Ticker _ticker = createTicker(_onFrame);
  final GlobalKey _meterKey = GlobalKey();
  final GlobalKey _plateKey = GlobalKey();
  late int _shownCoins = widget.coins;
  List<RewardLine> _lines = const [];
  double _clock = 0;
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    unawaited(_ticker.start());
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _onFrame(Duration now) {
    final seconds = now.inMicroseconds / 1e6;
    final dt = math.min(seconds - _clock, 0.1);
    _clock = seconds;
    for (final cue in _run.advance(dt)) {
      widget.feedback.play(cue);
    }
    setState(() {});
  }

  Future<void> _spin() async {
    if (_run.phase != SpinPhase.ready) return;
    widget.feedback.play(SigSound.ui);
    setState(_run.begin);
    final draw = await widget.onSpin();
    if (!mounted) return;
    if (draw == null) {
      setState(_run.refuse);
      return;
    }
    setState(() {
      _lines = draw.lines;
      _run.start(draw.section, still: MediaQuery.disableAnimationsOf(context));
    });
  }

  /// COLLECT: coins fly from the plate into the meter, which then rolls
  /// up to the saved balance; other items lift away. Then the generator
  /// closes. Nothing here grants anything: the spin was saved already.
  Future<void> _collect() async {
    if (_closing) return;
    _closing = true;
    widget.feedback.play(SigSound.collect);
    final coins = _lines.whereType<CoinsLine>().fold(0, (s, l) => s + l.amount);
    final still = MediaQuery.disableAnimationsOf(context);
    final from = SigRewardFlight.centreOf(_plateKey);
    setState(_run.collect);
    if (coins > 0 && from != null && !still) {
      SigRewardFlight.coins(
        context,
        from: from,
        to: _meterKey,
        palette: SignaturePalette.darkMode,
      );
      await Future<void>.delayed(SigMotion.coinFlight * 0.7);
    }
    if (!mounted) return;
    setState(() => _shownCoins = widget.coins + coins);
    if (!still) await Future<void>.delayed(SigMotion.coinRoll);
    if (mounted) widget.onClose();
  }

  @override
  Widget build(BuildContext context) {
    const p = SignaturePalette.darkMode;
    final still = MediaQuery.disableAnimationsOf(context);
    final energy = p.energyOf(0);
    return SigSystemBarsRegion(
      dark: true,
      child: Material(
        color: p.backgroundTop,
        child: LayoutBuilder(
          builder: (context, box) {
            final size = box.biggest;
            final f = SceneFrame(size);
            final ring = f.point(SceneFixtures.spinRing);
            final rotor = f.w(SceneFixtures.spinRingInner + 0.026);
            final r = _run;
            final face = ring + Offset(0, -rotor * 0.6);
            final ohmi = math.min(160.0, size.width * 0.37);
            final floor = f.at(0, SceneFixtures.spinConduitBottom).dy;
            return Stack(
              children: [
                const Positioned.fill(
                  child: SceneBackdrop(scene: 'spin_chamber'),
                ),
                Positioned.fill(
                  child: CustomPaint(
                    painter: SpinConduitPainter(
                      frame: f,
                      colour: energy,
                      flow: still ? 0 : r.flow,
                      charge: r.surge,
                      time: _clock,
                    ),
                  ),
                ),
                Positioned.fill(
                  child: CustomPaint(
                    painter: SpinSpotlightPainter(
                      frame: f,
                      colour: p.gold,
                      k: r.spotlight,
                      burst: r.burst,
                    ),
                  ),
                ),
                Positioned(
                  left: ring.dx - rotor,
                  top: ring.dy - rotor,
                  width: rotor * 2,
                  height: rotor * 2,
                  child: GestureDetector(
                    onTap: () => setState(r.skip),
                    child: SigSpinMachine(
                      palette: p,
                      wheel: widget.wheel,
                      angle: r.angle,
                      speed: r.speed,
                      charge: r.chargeLevel,
                      kick: r.kick,
                      landed: r.landed,
                      lit: r.lit,
                      time: _clock,
                      pedestal: false,
                    ),
                  ),
                ),
                Positioned(
                  left: ring.dx - rotor,
                  top: ring.dy - rotor,
                  width: rotor * 2,
                  height: rotor * 2,
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: SpinStreakPainter(
                        angle: r.angle,
                        speed: r.speed,
                        colour: Colors.white,
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: SpinBulbRingPainter(
                        frame: f,
                        energy: energy,
                        gold: p.gold,
                        phase: r.bulbPhase(_clock),
                        speed: r.speed,
                        win: r.lit,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: -ohmi * 0.06,
                  top: floor - ohmi * 0.98,
                  child: SigOhmiActor(
                    act: r.ohmiAct,
                    height: ohmi,
                    time: _clock,
                    look: r.ohmiLook,
                    still: still,
                  ),
                ),
                if (r.landed case final win? when r.extract > 0)
                  Positioned.fill(
                    child: SigSpinPrize(
                      frame: f,
                      from: face,
                      lines: _lines,
                      prize: widget.wheel.sections[win].prize,
                      k: r.extract,
                      plate: r.plate,
                      gone: r.gone,
                      time: _clock,
                      plateKey: _plateKey,
                      plateLimit:
                          size.height -
                          MediaQuery.paddingOf(context).bottom -
                          178,
                    ),
                  ),
                SigSpinChrome(
                  wheel: widget.wheel,
                  phase: r.phase,
                  meter: SigSceneCoinMeter(key: _meterKey, amount: _shownCoins),
                  untilNext: widget.untilNext,
                  onSpin: () => unawaited(_spin()),
                  onSkip: () => setState(r.skip),
                  onCollect: () => unawaited(_collect()),
                  onClose: widget.onClose,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
