import 'dart:math' as math;

import 'package:flutter/animation.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/features/spin/sig_spin_machine.dart';
import 'package:snap_circuit/services/audio/sig_feedback.dart';
import 'package:snap_circuit/shared/signature/sig_ohmi_actor.dart';

enum SpinPhase { ready, drawing, spinning, revealed, collecting, used }

/// The Power Spin timeline (Phase 18C), apart from any widget so it can
/// be tested frame by frame. One run: charge (wind-back while energy
/// climbs the conduits) → turn (brisk start, long deceleration, a hair
/// past the target) → settle → highlight (the winning face lights) →
/// extract (the prize is drawn onto the plinth). The landing section is
/// the saved one; the timeline only animates towards it.
class SpinRun {
  SpinRun({required this.sections, required bool canSpin, int? lastSection})
    : phase = canSpin ? SpinPhase.ready : SpinPhase.used,
      landed = canSpin ? null : lastSection {
    if (lastSection != null && !canSpin) {
      _from = _to = SigSpinMachine.restingAngle(lastSection, sections);
    }
  }

  final int sections;
  SpinPhase phase;
  int? landed;

  static const double windBack = 0.22;
  static const double overshoot = 0.07;
  static const int turns = 6;

  static double _s(Duration d) => d.inMicroseconds / 1e6;
  static final double charge = _s(SigMotion.spinCharge);
  static final double turn = _s(SigMotion.spinTurn);
  static final double settle = _s(SigMotion.spinSettle);
  static final double highlight = _s(SigMotion.spinHighlight);
  static final double extractTime = _s(SigMotion.spinExtract);
  static double get landAt => charge + turn + settle;
  static double get revealAt => landAt + highlight + extractTime;
  static const double plateTime = 0.3;
  static const double collectTime = 0.45;

  double _from = 0;
  double _to = 0;
  double _t = 0;
  double _collect = 0;
  double _bulb = 0;
  double kick = 0;
  int _lastSpoke = 0;
  bool _charged = false;
  bool _landCue = false;
  bool _revealCue = false;

  /// Seconds into the run (charge start = 0).
  double get elapsed => _t;

  void begin() => phase = SpinPhase.drawing;
  void refuse() => phase = SpinPhase.used;

  /// Starts the run to the saved [section]; [still] (reduced motion)
  /// shows the result at once.
  void start(int section, {bool still = false}) {
    final from = _to;
    landed = section;
    _from = from;
    final rest = SigSpinMachine.restingAngle(section, sections);
    _to = from + (rest - from) % (2 * math.pi) + 2 * math.pi * turns;
    _t = 0;
    _charged = _landCue = _revealCue = false;
    _lastSpoke = ((from - windBack) / (2 * math.pi / sections)).floor();
    phase = SpinPhase.spinning;
    if (still) skip();
  }

  /// SKIP: straight to the revealed prize (same saved result).
  void skip() {
    if (phase != SpinPhase.spinning) return;
    _t = revealAt + plateTime;
    phase = SpinPhase.revealed;
  }

  void collect() {
    if (phase == SpinPhase.revealed) phase = SpinPhase.collecting;
  }

  /// Advances [dt] seconds; returns the sound cues reached this frame,
  /// each played once per run.
  List<SigSound> advance(double dt) {
    final cues = <SigSound>[];
    kick = math.max(0, kick - dt * 9);
    _bulb += dt * (0.36 + 2.6 * speed);
    if (phase == SpinPhase.collecting) {
      _collect = math.min(1, _collect + dt / collectTime);
    }
    if (phase == SpinPhase.spinning) {
      if (!_charged) {
        _charged = true;
        cues.add(SigSound.wheelCharge);
      }
      _t += dt;
      final spoke = (angle / (2 * math.pi / sections)).floor();
      if (spoke != _lastSpoke && _t > charge && _t < landAt) {
        _lastSpoke = spoke;
        kick = 1;
        cues.add(SigSound.wheelTick);
      }
      if (_t >= revealAt) phase = SpinPhase.revealed;
    } else if (phase == SpinPhase.revealed) {
      _t += dt;
    }
    if (_t >= landAt && !_landCue && phase != SpinPhase.used) {
      _landCue = true;
      cues.add(SigSound.wheelLand);
    }
    if (_t >= revealAt && !_revealCue && phase != SpinPhase.used) {
      _revealCue = true;
      cues.add(SigSound.rewardReveal);
    }
    return cues;
  }

  double get angle {
    if (phase != SpinPhase.spinning || _t >= landAt) return _to;
    final e = _t;
    final back = _from - windBack;
    if (e < charge) {
      return _from - windBack * Curves.easeInOut.transform(e / charge);
    }
    final past = _to + overshoot;
    if (e < charge + turn) {
      final k = (e - charge) / turn;
      return back + (past - back) * const Cubic(0.32, 0, 0.12, 1).transform(k);
    }
    final k = ((e - charge - turn) / settle).clamp(0.0, 1.0);
    return past - overshoot * Curves.easeOutBack.transform(k).clamp(0.0, 1.1);
  }

  /// Rotor speed 0…1 (bulb chase, rim arc, conduit flow).
  double get speed {
    if (phase != SpinPhase.spinning || _t < charge || _t > charge + turn) {
      return 0;
    }
    final k = (_t - charge) / turn;
    return (k < 0.15 ? k / 0.15 : math.pow(1 - k, 1.3)).toDouble();
  }

  /// The reactor's glow 0…1.
  double get chargeLevel => switch (phase) {
    SpinPhase.ready => 0.12,
    SpinPhase.drawing => 0.3,
    SpinPhase.spinning when _t < charge => 0.3 + 0.7 * _t / charge,
    SpinPhase.spinning => (1 - (_t - charge) / (turn * 0.4)).clamp(0.0, 1.0),
    _ => 0,
  };

  /// The start-up surge along the conduits, 0…1 during the charge.
  double get surge =>
      phase == SpinPhase.spinning && _t < charge ? _t / charge : 0;

  double get flow => phase == SpinPhase.spinning
      ? 0.3 + 0.7 * speed
      : (phase == SpinPhase.drawing ? 0.3 : 0);

  double _ramp(double start, double length) =>
      ((_t - start) / length).clamp(0.0, 1.0);

  double get lit => phase == SpinPhase.used ? 0 : _ramp(landAt, highlight);
  double get extract =>
      phase == SpinPhase.used ? 0 : _ramp(landAt + highlight, extractTime);
  double get plate =>
      phase == SpinPhase.used ? 0 : _ramp(revealAt - 0.1, plateTime);
  double get spotlight => math.max(extract, 0.0) * (1 - _collect);
  double get burst =>
      phase == SpinPhase.used ? 0 : _ramp(revealAt - 0.15, 0.55);
  double get gone => _collect;

  double bulbPhase(double clock) => _bulb;

  OhmiAct get ohmiAct => switch (phase) {
    SpinPhase.ready => OhmiAct.idle,
    SpinPhase.drawing => OhmiAct.operate,
    SpinPhase.spinning when _t < charge => OhmiAct.operate,
    SpinPhase.spinning when _t < landAt + highlight => OhmiAct.watch,
    SpinPhase.spinning || SpinPhase.revealed => OhmiAct.cheer,
    SpinPhase.collecting => OhmiAct.present,
    SpinPhase.used => OhmiAct.think,
  };

  /// Ohmi watches the wheel, then the prize on the plinth.
  Offset get ohmiLook =>
      extract > 0.3 ? const Offset(0.9, 0.2) : const Offset(0.8, -0.9);
}
