import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/features/daily/sig_daily_sheet.dart';
import 'package:snap_circuit/features/rewards/reward_art.dart';
import 'package:snap_circuit/features/rewards/sig_reward_stage.dart';
import 'package:snap_circuit/features/spin/sig_spin_machine.dart';
import 'package:snap_circuit/features/spin/sig_spin_odds.dart';
import 'package:snap_circuit/game/economy/power_spin.dart';
import 'package:snap_circuit/game/progression/reward_delta.dart';
import 'package:snap_circuit/services/audio/sig_feedback.dart';
import 'package:snap_circuit/shared/signature/sig_button.dart';

/// What a spin saved: the section it landed on and what it paid.
typedef SpinDraw = ({int section, List<RewardLine> lines});

/// The Daily Power Spin sheet (Phase 17, D-072; machine Phase 18B). SPIN
/// asks [onSpin] to draw, pay and save the outcome first; only then does
/// the machine run, to the saved section: the reactor charges, the rotor
/// winds back, accelerates, decelerates with the pointer ticking on every
/// spoke, overshoots a hair and settles, and the prize lifts out. SKIP
/// jumps to the same result, so neither timing nor tapping can change it.
/// The odds are listed under the machine.
class SigSpinSheet extends StatefulWidget {
  const SigSpinSheet({
    required this.palette,
    required this.wheel,
    required this.canSpin,
    required this.lastSection,
    required this.untilNext,
    required this.onSpin,
    required this.onClose,
    this.feedback = const SigFeedbackSilent(),
    super.key,
  });

  final SignaturePalette palette;
  final PowerSpinConfig wheel;
  final bool canSpin;

  /// Where the last spin landed (shown at rest), if any.
  final int? lastSection;

  /// Time until the next free spin (local midnight).
  final Duration Function() untilNext;

  /// Draws and saves a spin; returns what it saved, or null if refused.
  final Future<SpinDraw?> Function() onSpin;
  final VoidCallback onClose;

  /// Charge, spoke ticks and landing (sound and haptics).
  final SigFeedback feedback;

  /// Full run, charge to settle (owner target 3.5–5 s).
  static Duration get spinTime =>
      SigMotion.spinCharge + SigMotion.spinTurn + SigMotion.spinSettle;

  /// Wind-back during the charge, and the overshoot before settling.
  static const double windBack = 0.22;
  static const double overshoot = 0.07;

  static const int turns = 6; // Full turns before the landing.

  @override
  State<SigSpinSheet> createState() => _SigSpinSheetState();
}

enum _Phase { ready, drawing, spinning, revealed, used }

class _SigSpinSheetState extends State<SigSpinSheet>
    with SingleTickerProviderStateMixin {
  late _Phase _phase = widget.canSpin ? _Phase.ready : _Phase.used;
  late int? _landed = widget.canSpin ? null : widget.lastSection;
  List<RewardLine> _lines = const [];
  double _from = 0;
  double _to = 0;
  double _elapsed = 0;
  double _revealed = 0;
  double _clock = 0;
  double _kick = 0;
  int _lastSpoke = 0;
  bool _charged = false;
  late final Ticker _ticker = createTicker(_onFrame);

  static double _s(Duration d) => d.inMicroseconds / 1e6;
  double get _charge => _s(SigMotion.spinCharge);
  double get _turn => _s(SigMotion.spinTurn);
  double get _settle => _s(SigMotion.spinSettle);
  double get _total => _charge + _turn + _settle;

  @override
  void initState() {
    super.initState();
    final last = _landed;
    if (last != null) {
      _from = _to = SigSpinMachine.restingAngle(
        last,
        widget.wheel.sections.length,
      );
      _revealed = 1;
    }
    _ticker.start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  /// Charge: wind back. Turn: brisk start, long deceleration, past the
  /// target by [SigSpinSheet.overshoot]. Settle: back onto it.
  double get _angle {
    if (_phase != _Phase.spinning) return _to;
    final e = _elapsed;
    final back = _from - SigSpinSheet.windBack;
    if (e < _charge) {
      return _from -
          SigSpinSheet.windBack * Curves.easeInOut.transform(e / _charge);
    }
    final past = _to + SigSpinSheet.overshoot;
    if (e < _charge + _turn) {
      final k = (e - _charge) / _turn;
      return back + (past - back) * const Cubic(0.3, 0, 0.1, 1).transform(k);
    }
    final k = ((e - _charge - _turn) / _settle).clamp(0.0, 1.0);
    return past - SigSpinSheet.overshoot * Curves.easeOut.transform(k);
  }

  double get _speed {
    if (_phase != _Phase.spinning || _elapsed < _charge) return 0;
    final k = ((_elapsed - _charge) / _turn).clamp(0.0, 1.0);
    return (k < 0.12 ? k / 0.12 : math.pow(1 - k, 1.4)).toDouble();
  }

  double get _chargeLevel {
    if (_phase == _Phase.drawing) return 0.3;
    if (_phase != _Phase.spinning) return _phase == _Phase.ready ? 0.1 : 0;
    if (_elapsed < _charge) return 0.3 + 0.7 * _elapsed / _charge;
    return (1 - (_elapsed - _charge) / (_turn * 0.4)).clamp(0.0, 1.0);
  }

  void _onFrame(Duration now) {
    final seconds = now.inMicroseconds / 1e6;
    final dt = math.min(seconds - _clock, 0.1);
    _clock = seconds;
    _kick = math.max(0, _kick - dt * 9);
    if (_phase == _Phase.spinning) _advance(dt);
    if (_phase == _Phase.revealed && _revealed < 1) {
      final length = _s(SigRewardStage.revealFor(math.max(1, _lines.length)));
      _revealed = math.min(1, _revealed + dt / length);
    }
    setState(() {});
  }

  void _advance(double dt) {
    if (!_charged) {
      _charged = true;
      widget.feedback.play(SigSound.wheelCharge);
    }
    _elapsed += dt;
    final n = widget.wheel.sections.length;
    final spoke = (_angle / (2 * math.pi / n)).floor();
    if (spoke != _lastSpoke && _elapsed > _charge) {
      _lastSpoke = spoke;
      _kick = 1;
      widget.feedback.play(SigSound.wheelTick);
    }
    if (_elapsed >= _total) _land();
  }

  void _land() {
    _phase = _Phase.revealed;
    _revealed = 0;
    widget.feedback.play(SigSound.wheelLand);
  }

  Future<void> _spin() async {
    if (_phase != _Phase.ready) return;
    setState(() => _phase = _Phase.drawing);
    final draw = await widget.onSpin();
    if (!mounted) return;
    if (draw == null) {
      setState(() => _phase = _Phase.used);
      return;
    }
    final n = widget.wheel.sections.length;
    final still = MediaQuery.disableAnimationsOf(context);
    final from = _to;
    setState(() {
      _landed = draw.section;
      _lines = draw.lines;
      _from = from;
      final rest = SigSpinMachine.restingAngle(draw.section, n);
      _to =
          from +
          (rest - from) % (2 * math.pi) +
          2 * math.pi * SigSpinSheet.turns;
      _elapsed = 0;
      _charged = false;
      _lastSpoke = ((from - SigSpinSheet.windBack) / (2 * math.pi / n)).floor();
      _phase = _Phase.spinning;
      if (still) {
        _land();
        _revealed = 1;
      }
    });
  }

  void _skip() {
    if (_phase == _Phase.spinning) setState(_land);
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final w = widget.wheel;
    final landed = _landed;
    final resting = _phase == _Phase.revealed || _phase == _Phase.used;
    final lift = _phase == _Phase.revealed && _lines.isNotEmpty;
    return SigSheetFrame(
      palette: p,
      children: [
        Text('DAILY', style: SigType.label.copyWith(color: p.textMuted)),
        Text(
          'POWER SPIN',
          style: SigType.headline.copyWith(color: p.text, fontSize: 26),
        ),
        const SizedBox(height: 18),
        Center(
          child: SizedBox(
            width: 244,
            child: GestureDetector(
              onTap: _skip,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Opacity(
                    opacity: lift ? 1 - 0.55 * _revealed : 1,
                    child: SigSpinMachine(
                      palette: p,
                      wheel: w,
                      angle: _angle,
                      speed: _speed,
                      charge: _chargeLevel,
                      kick: _kick,
                      landed: resting ? landed : null,
                      time: _clock,
                    ),
                  ),
                  if (lift)
                    Positioned(
                      left: -30,
                      right: -30,
                      top: 40,
                      child: SigRewardStage(
                        palette: p,
                        lines: _lines,
                        reveal: _revealed,
                        intensity: RewardIntensity.standard,
                        time: _clock,
                        plate: true,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (resting && landed != null)
          _Reveal(
            palette: p,
            prize: w.sections[landed].prize,
            today: _phase == _Phase.revealed,
          ),
        if (_phase == _Phase.used || _phase == _Phase.revealed)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              'Next free spin in ${_hms(widget.untilNext())}',
              textAlign: TextAlign.center,
              style: SigType.body.copyWith(color: p.textMuted),
            ),
          ),
        const SizedBox(height: 12),
        switch (_phase) {
          _Phase.ready || _Phase.drawing => SigButton(
            palette: p,
            label: 'SPIN  ·  FREE TODAY',
            colour: p.success,
            onPressed: _phase == _Phase.ready ? _spin : null,
          ),
          _Phase.spinning => SigButton.secondary(
            palette: p,
            label: 'SKIP',
            onPressed: _skip,
          ),
          _Phase.revealed || _Phase.used => SigButton(
            palette: p,
            label: 'DONE',
            onPressed: widget.onClose,
          ),
        },
        const SizedBox(height: 12),
        SigSpinOdds(palette: p, wheel: w),
      ],
    );
  }

  static String _hms(Duration d) {
    String two(int n) => n.toString().padLeft(2, '0');
    final s = d.isNegative ? Duration.zero : d;
    return '${two(s.inHours)}:${two(s.inMinutes % 60)}:${two(s.inSeconds % 60)}';
  }
}

class _Reveal extends StatelessWidget {
  const _Reveal({
    required this.palette,
    required this.prize,
    required this.today,
  });

  final SignaturePalette palette;
  final SpinPrize prize;
  final bool today;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: today ? 0.6 : 1, end: 1),
      duration: SigMotion.panelIn,
      curve: Curves.easeOutBack,
      builder: (context, k, child) => Transform.scale(scale: k, child: child),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: p.surfaceHigh,
          borderRadius: BorderRadius.circular(SigRadii.button),
          border: Border.all(color: p.gold, width: 2),
        ),
        child: Text(
          '${today ? 'YOU WON' : 'TODAY'}: ${spinPrizeText(prize).toUpperCase()}',
          textAlign: TextAlign.center,
          style: SigType.label.copyWith(color: p.text),
        ),
      ),
    );
  }
}
