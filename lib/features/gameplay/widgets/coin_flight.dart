import 'package:flutter/material.dart';

import 'package:snap_circuit/app/theme/tokens/dimensions.dart';
import 'package:snap_circuit/features/gameplay/widgets/hud_icons.dart';

/// Coins arcing from the reward to the HUD balance. Purely visual: the
/// balance was saved before the flight; the HUD only holds the display
/// until [onArrived] (so the count never jumps or double-counts).
class CoinFlight extends StatefulWidget {
  const CoinFlight({
    required this.from,
    required this.to,
    required this.count,
    required this.onArrived,
    super.key,
  });

  static const int maxCoins = 8;

  /// The flight from [from] to [to] in [layer]'s coordinates, or null
  /// while any of them is not laid out.
  static (Offset, Offset)? measure({
    required GlobalKey layer,
    required GlobalKey from,
    required GlobalKey to,
  }) {
    final stack = layer.currentContext?.findRenderObject();
    if (stack is! RenderBox) return null;
    Offset? centre(GlobalKey key) {
      final box = key.currentContext?.findRenderObject();
      if (box is! RenderBox || !box.hasSize) return null;
      return box.localToGlobal(box.size.center(Offset.zero), ancestor: stack);
    }

    final a = centre(from);
    final b = centre(to);
    return a == null || b == null ? null : (a, b);
  }

  /// Centres of the reward coin and the HUD coin, in the coordinates of the
  /// layer this widget fills.
  final Offset from;
  final Offset to;
  final int count;
  final VoidCallback onArrived;

  @override
  State<CoinFlight> createState() => _CoinFlightState();
}

class _CoinFlightState extends State<CoinFlight>
    with SingleTickerProviderStateMixin {
  late final AnimationController _t = AnimationController(
    vsync: this,
    duration: Motion.coinFlight,
  );

  @override
  void initState() {
    super.initState();
    _t.forward().whenComplete(() {
      if (mounted) widget.onArrived();
    });
  }

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.count.clamp(1, CoinFlight.maxCoins);
    final from = widget.from;
    final to = widget.to;
    const size = HudTokens.icon;
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _t,
        builder: (context, _) => Stack(
          children: [
            for (var i = 0; i < n; i++)
              if (_progress(i, n) case final p when p > 0 && p < 1)
                Positioned(
                  left: _at(from, to, p, i).dx - size / 2,
                  top: _at(from, to, p, i).dy - size / 2,
                  child: Transform.scale(
                    scale: 1 - 0.3 * p,
                    child: const CoinIcon(size: size),
                  ),
                ),
          ],
        ),
      ),
    );
  }

  /// Coin [i] leaves slightly after coin i-1.
  double _progress(int i, int n) {
    const spread = 0.35;
    final start = n == 1 ? 0.0 : spread * i / (n - 1);
    return ((_t.value - start) / (1 - spread)).clamp(0.0, 1.0);
  }

  /// A quadratic arc that bows sideways, a little differently per coin.
  Offset _at(Offset a, Offset b, double p, int i) {
    final e = Curves.easeInOutCubic.transform(p);
    final bow = (i.isEven ? 1 : -1) * (24 + 6 * (i % 3)).toDouble();
    final mid = (Offset.lerp(a, b, 0.5) ?? a) + Offset(bow, -Space.xxl);
    final u = 1 - e;
    return a * (u * u) + mid * (2 * u * e) + b * (e * e);
  }
}
