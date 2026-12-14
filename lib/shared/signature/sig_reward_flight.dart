import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/shared/signature/sig_icons.dart';
import 'package:snap_circuit/shared/signature/sig_ink.dart';
import 'package:snap_circuit/shared/signature/sig_layers.dart';

/// Rewards that travel (Phase 17.4): coins fly from where they were won
/// to a coin counter, which rolls up as they land. Purely visual: the
/// balance is already saved before anything moves, and under reduced
/// motion nothing flies.
abstract final class SigRewardFlight {
  /// Flies [count] coins from the centre of [from] to the centre of
  /// [to] over the whole screen, then removes itself.
  /// [from] is a global position taken before the reward was claimed
  /// (see [centreOf]), since the claimed widget may be gone by now.
  static void coins(
    BuildContext context, {
    required Offset from,
    required GlobalKey to,
    required SignaturePalette palette,
    int count = 7,
  }) {
    if (MediaQuery.disableAnimationsOf(context)) return;
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    final a = from;
    final b = centreOf(to);
    if (overlay == null || b == null) return;
    final box = overlay.context.findRenderObject();
    if (box is! RenderBox) return;
    final start = box.globalToLocal(a);
    final end = box.globalToLocal(b);
    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _Flight(
        palette: palette,
        from: start,
        to: end,
        count: count,
        onDone: () => entry.remove(),
      ),
    );
    overlay.insert(entry);
  }

  /// The global centre of [key]'s widget, or null when it is not laid out.
  static Offset? centreOf(GlobalKey key) {
    final box = key.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.hasSize || !box.attached) return null;
    return box.localToGlobal(box.size.center(Offset.zero));
  }
}

class _Flight extends StatefulWidget {
  const _Flight({
    required this.palette,
    required this.from,
    required this.to,
    required this.count,
    required this.onDone,
  });

  final SignaturePalette palette;
  final Offset from;
  final Offset to;
  final int count;
  final VoidCallback onDone;

  @override
  State<_Flight> createState() => _FlightState();
}

class _FlightState extends State<_Flight> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: SigMotion.coinFlight,
  );

  @override
  void initState() {
    super.initState();
    unawaited(_c.forward().whenComplete(widget.onDone));
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (context, _) => SigCoinFlight(
      palette: widget.palette,
      k: _c.value,
      from: widget.from,
      to: widget.to,
      count: widget.count,
    ),
  );
}

/// A coin counter that rolls up (or down) to a new [amount] and bumps as
/// it changes. Screen readers hear the real balance at once.
class SigRollingCoins extends StatefulWidget {
  const SigRollingCoins({
    required this.palette,
    required this.amount,
    this.size = 26,
    this.delay = Duration.zero,
    super.key,
  });

  final SignaturePalette palette;
  final int amount;
  final double size;

  /// Waits this long before rolling (lets flying coins land first).
  final Duration delay;

  @override
  State<SigRollingCoins> createState() => _SigRollingCoinsState();
}

class _SigRollingCoinsState extends State<SigRollingCoins>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: SigMotion.coinRoll,
    value: 1,
  );
  late int _from = widget.amount;
  late int _to = widget.amount;
  Timer? _wait;

  @override
  void didUpdateWidget(SigRollingCoins old) {
    super.didUpdateWidget(old);
    if (old.amount == widget.amount) return;
    _from = _shown;
    _to = widget.amount;
    _wait?.cancel();
    if (MediaQuery.disableAnimationsOf(context)) {
      _c.value = 1;
      return;
    }
    _c.value = 0;
    _wait = Timer(widget.delay, () {
      if (mounted) unawaited(_c.forward());
    });
  }

  int get _shown {
    final k = Curves.easeOutCubic.transform(_c.value);
    return (_from + (_to - _from) * k).round();
  }

  @override
  void dispose() {
    _wait?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    return Semantics(
      label: '${widget.amount} coins',
      excludeSemantics: true,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final bump = _c.value > 0 && _c.value < 1
              ? 1 + 0.12 * math.sin(math.pi * _c.value)
              : 1.0;
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Transform.scale(
                scale: bump,
                child: SigArt(
                  size: widget.size,
                  draw: (c) => SigIcons.coin(c, p, spin: _c.value % 1),
                ),
              ),
              const SizedBox(width: 5),
              Text(
                '$_shown',
                style: SigType.counter.copyWith(
                  color: p.text,
                  fontSize: widget.size * 0.85,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
