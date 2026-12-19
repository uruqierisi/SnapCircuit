import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/features/rewards/scene_frame.dart';
import 'package:snap_circuit/features/rewards/sig_scene_coin_meter.dart';
import 'package:snap_circuit/shared/signature/sig_ohmi_actor.dart';

/// The top of Ohmi's Power Workshop (Phase 18C): the illustrated
/// workshop with its counter, glinting energy jars, Ohmi behind the
/// counter, the store's name and the coin balance. Compact, so products
/// show on the first screen.
class SigWorkshopHeader extends StatefulWidget {
  const SigWorkshopHeader({
    required this.coins,
    this.meterKey,
    this.act = OhmiAct.idle,
    super.key,
  });

  /// The balance shown (a presentation value during a delivery).
  final int coins;
  final GlobalKey? meterKey;

  /// Ohmi's act (presents a delivered product).
  final OhmiAct act;

  static const double height = 196;

  /// The workshop illustration is 1200 × 800.
  static const double aspect = 1.5;

  /// Energy jars on the shelf (fractions of the illustration), glinting.
  static const List<Offset> jars = [
    Offset(0.383, 0.17),
    Offset(0.45, 0.17),
    Offset(0.517, 0.19),
    Offset(0.55, 0.22),
    Offset(0.317, 0.575),
  ];

  @override
  State<SigWorkshopHeader> createState() => _SigWorkshopHeaderState();
}

class _SigWorkshopHeaderState extends State<SigWorkshopHeader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _loop.stop();
    } else if (!_loop.isAnimating) {
      unawaited(_loop.repeat());
    }
  }

  @override
  void dispose() {
    _loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const p = SignaturePalette.darkMode;
    final top = MediaQuery.paddingOf(context).top;
    final still = MediaQuery.disableAnimationsOf(context);
    return SizedBox(
      height: SigWorkshopHeader.height + top,
      child: LayoutBuilder(
        builder: (context, box) {
          final size = box.biggest;
          final f = SceneFrame(size, aspect: SigWorkshopHeader.aspect);
          final ohmi = math.min(124.0, size.height * 0.62);
          return ClipRRect(
            borderRadius: const BorderRadius.vertical(
              bottom: Radius.circular(SigRadii.sheet),
            ),
            child: Stack(
              children: [
                const Positioned.fill(
                  child: SceneBackdrop(
                    scene: 'store_workshop',
                    aspect: SigWorkshopHeader.aspect,
                    top: 0.6,
                    bottom: 0.15,
                  ),
                ),
                Positioned.fill(
                  child: AnimatedBuilder(
                    animation: _loop,
                    builder: (context, _) => CustomPaint(
                      painter: _Glints(f, _loop.value, p.energyOf(0)),
                    ),
                  ),
                ),
                Positioned(
                  right: 6,
                  bottom: 2,
                  child: AnimatedBuilder(
                    animation: _loop,
                    builder: (context, _) => SigOhmiActor(
                      act: widget.act,
                      height: ohmi,
                      time: _loop.value * 6,
                      look: const Offset(-0.8, 0.3),
                      mirror: true,
                      still: still,
                    ),
                  ),
                ),
                Positioned(
                  left: 16,
                  top: top + 10,
                  right: ohmi,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "OHMI'S",
                        style: SigType.label.copyWith(
                          color: p.gold,
                          letterSpacing: 2,
                        ),
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          'POWER WORKSHOP',
                          style: SigType.headline.copyWith(
                            color: p.text,
                            fontSize: 28,
                            shadows: [Shadow(color: p.shadow, blurRadius: 8)],
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      SigSceneCoinMeter(
                        key: widget.meterKey,
                        amount: widget.coins,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Slow glints travelling over the shelf's energy jars.
class _Glints extends CustomPainter {
  _Glints(this.frame, this.t, this.colour);

  final SceneFrame frame;
  final double t;
  final Color colour;

  @override
  void paint(Canvas canvas, Size size) {
    const jars = SigWorkshopHeader.jars;
    for (var i = 0; i < jars.length; i++) {
      final phase = (t * 2 + i / jars.length) % 1;
      final a = math.pow(math.sin(phase * math.pi), 6).toDouble();
      if (a < 0.02) continue;
      final c = frame.point(jars[i]);
      final r = frame.w(0.012);
      canvas.drawCircle(
        c,
        r * 2.5,
        Paint()
          ..color = colour.withValues(alpha: 0.5 * a)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 1.5),
      );
    }
  }

  @override
  bool shouldRepaint(_Glints old) => old.t != t;
}
