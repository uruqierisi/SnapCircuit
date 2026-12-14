import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/features/daily/sig_daily_sheet.dart';
import 'package:snap_circuit/features/spin/sig_spin_wheel.dart';
import 'package:snap_circuit/game/economy/power_spin.dart';
import 'package:snap_circuit/shared/signature/sig_button.dart';

/// Text for a Power Spin prize.
String spinPrizeText(SpinPrize prize) => switch (prize) {
  SpinGift(:final reward) => dailyRewardText(reward),
  SpinLives(:final coinsIfFull) => 'Full lives (or $coinsIfFull coins)',
  SpinCrate(:final crate) =>
    'Energy Crate: ${crate.contents.map(dailyRewardText).join(' + ')}',
};

/// The Daily Power Spin sheet (Phase 17, D-072). SPIN asks [onSpin] to
/// draw, pay and save the outcome first; only then does the rotor turn,
/// to the saved section. SKIP jumps to the same result, so neither timing
/// nor tapping can change it. The odds are listed under the wheel.
class SigSpinSheet extends StatefulWidget {
  const SigSpinSheet({
    required this.palette,
    required this.wheel,
    required this.canSpin,
    required this.lastSection,
    required this.untilNext,
    required this.onSpin,
    required this.onTick,
    required this.onClose,
    super.key,
  });

  final SignaturePalette palette;
  final PowerSpinConfig wheel;
  final bool canSpin;

  /// Where the last spin landed (shown at rest), if any.
  final int? lastSection;

  /// Time until the next free spin (local midnight).
  final Duration Function() untilNext;

  /// Draws and saves a spin; returns the section, or null if refused.
  final Future<int?> Function() onSpin;

  /// Called as segments pass the brush (sound and haptics).
  final VoidCallback onTick;
  final VoidCallback onClose;

  /// Full spin time.
  static const Duration spinTime = Duration(milliseconds: 4200);

  @override
  State<SigSpinSheet> createState() => _SigSpinSheetState();
}

enum _Phase { ready, drawing, spinning, revealed, used }

class _SigSpinSheetState extends State<SigSpinSheet>
    with SingleTickerProviderStateMixin {
  late _Phase _phase = widget.canSpin ? _Phase.ready : _Phase.used;
  late int? _landed = widget.canSpin ? null : widget.lastSection;
  double _from = 0;
  double _to = 0;
  double _elapsed = 0;
  double _clock = 0;
  int _lastTick = 0;
  late final Ticker _ticker = createTicker(_onFrame);

  @override
  void initState() {
    super.initState();
    final last = _landed;
    if (last != null) {
      _from = _to = SigSpinWheel.restingAngle(
        last,
        widget.wheel.sections.length,
      );
    }
    _ticker.start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  double get _t =>
      (_elapsed / (SigSpinSheet.spinTime.inMicroseconds / 1e6)).clamp(0, 1);

  /// Accelerates, then decelerates smoothly into the result.
  double get _angle =>
      _from + (_to - _from) * Curves.easeInOutCubic.transform(_t);

  double get _speed {
    if (_phase != _Phase.spinning) return 0;
    final t = _t;
    return (t < 0.3 ? t / 0.3 : (1 - t) / 0.7).clamp(0, 1);
  }

  void _onFrame(Duration now) {
    final seconds = now.inMicroseconds / 1e6;
    final dt = seconds - _clock;
    _clock = seconds;
    if (_phase == _Phase.spinning) {
      _elapsed += dt;
      final n = widget.wheel.sections.length;
      final tick = (_angle / (2 * math.pi / n)).floor();
      if (tick != _lastTick) {
        _lastTick = tick;
        widget.onTick();
      }
      if (_t >= 1) _phase = _Phase.revealed;
    }
    setState(() {});
  }

  Future<void> _spin() async {
    if (_phase != _Phase.ready) return;
    setState(() => _phase = _Phase.drawing);
    final section = await widget.onSpin();
    if (!mounted) return;
    if (section == null) {
      setState(() => _phase = _Phase.used);
      return;
    }
    final n = widget.wheel.sections.length;
    final still = MediaQuery.disableAnimationsOf(context);
    setState(() {
      _landed = section;
      _from = _angle;
      _to = SigSpinWheel.restingAngle(section, n) + 2 * math.pi * 6;
      _elapsed = still ? 1e9 : 0;
      _lastTick = (_from / (2 * math.pi / n)).floor();
      _phase = still ? _Phase.revealed : _Phase.spinning;
    });
  }

  void _skip() {
    if (_phase == _Phase.spinning) {
      setState(() {
        _elapsed = 1e9;
        _phase = _Phase.revealed;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final w = widget.wheel;
    final landed = _landed;
    final resting = _phase == _Phase.revealed || _phase == _Phase.used;
    return SigSheetFrame(
      palette: p,
      children: [
        Text('DAILY', style: SigType.label.copyWith(color: p.textMuted)),
        Text(
          'POWER SPIN',
          style: SigType.headline.copyWith(color: p.text, fontSize: 26),
        ),
        const SizedBox(height: 10),
        Center(
          child: SizedBox(
            width: 280,
            child: GestureDetector(
              onTap: _skip,
              child: SigSpinWheel(
                palette: p,
                wheel: w,
                angle: _angle,
                speed: _speed,
                landed: resting ? landed : null,
                time: _clock,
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
        _Odds(palette: p, wheel: w),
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

/// The published odds of every section.
class _Odds extends StatelessWidget {
  const _Odds({required this.palette, required this.wheel});

  final SignaturePalette palette;
  final PowerSpinConfig wheel;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'ODDS · EVERY SPIN PAYS · NO PURCHASE OR AD NEEDED',
          style: SigType.label.copyWith(color: p.textMuted, fontSize: 11),
        ),
        const SizedBox(height: 4),
        for (final (i, s) in wheel.sections.indexed)
          Row(
            children: [
              Expanded(
                child: Text(
                  spinPrizeText(s.prize),
                  style: SigType.body.copyWith(color: p.text, fontSize: 12),
                ),
              ),
              Text(
                '${(wheel.chance(i) * 100).toStringAsFixed(0)} %',
                style: SigType.label.copyWith(color: p.text, fontSize: 12),
              ),
            ],
          ),
      ],
    );
  }
}
