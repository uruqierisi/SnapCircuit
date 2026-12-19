import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/app/theme/system_bars.dart';
import 'package:snap_circuit/features/cosmetics/sig_cosmetic_preview.dart';
import 'package:snap_circuit/game/cosmetics/cosmetic_catalog.dart';
import 'package:snap_circuit/shared/signature/sig_widgets.dart';

/// The unlock celebration after buying a look (Phase 17.9): light rays
/// turn behind the new look, which pops in on a spring; then the name
/// and EQUIPPED. Static under reduced motion. Tap anywhere or the button
/// to close.
class SigLookUnlocked extends StatefulWidget {
  const SigLookUnlocked({
    required this.palette,
    required this.item,
    required this.onDone,
    super.key,
  });

  final SignaturePalette palette;
  final CosmeticItem item;
  final VoidCallback onDone;

  static const Duration entrance = Duration(milliseconds: 900);

  @override
  State<SigLookUnlocked> createState() => _SigLookUnlockedState();
}

class _SigLookUnlockedState extends State<SigLookUnlocked>
    with SingleTickerProviderStateMixin {
  late final AnimationController _in = AnimationController(
    vsync: this,
    duration: SigLookUnlocked.entrance,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _in.value = 1;
    } else if (!_in.isAnimating && _in.value == 0) {
      _in.forward();
    }
  }

  @override
  void dispose() {
    _in.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final still = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      liveRegion: true,
      label: 'New look unlocked: ${widget.item.name}. Equipped.',
      child: SigSystemBarsRegion(
        dark: true,
        child: GestureDetector(
          onTap: widget.onDone,
          child: ColoredBox(
            color: p.scrim,
            child: SafeArea(
              child: SigClock(
                builder: (context, time) => AnimatedBuilder(
                  animation: _in,
                  builder: (context, _) {
                    final k = _in.value;
                    final pop = SigMotion.popCurve.transform(
                      (k / 0.6).clamp(0.0, 1.0),
                    );
                    final text = ((k - 0.45) / 0.4).clamp(0.0, 1.0);
                    return Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox.square(
                          dimension: 260,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Positioned.fill(
                                child: CustomPaint(
                                  painter: _Rays(
                                    colour: p.gold,
                                    turn: still ? 0 : time * 0.35,
                                    strength: k,
                                  ),
                                ),
                              ),
                              Transform.scale(
                                scale: 0.3 + 0.7 * pop,
                                child: Container(
                                  width: 170,
                                  height: 170,
                                  decoration: BoxDecoration(
                                    color: p.surface,
                                    borderRadius: BorderRadius.circular(
                                      SigRadii.panel,
                                    ),
                                    border: Border.all(color: p.gold, width: 3),
                                    boxShadow: [
                                      BoxShadow(
                                        color: p.gold.withValues(alpha: 0.5),
                                        blurRadius: 24,
                                      ),
                                    ],
                                  ),
                                  padding: const EdgeInsets.all(10),
                                  child: SigCosmeticPreview(
                                    palette: p,
                                    item: widget.item,
                                    t: still ? 0.6 : time,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Opacity(
                          opacity: text,
                          child: Column(
                            children: [
                              Text(
                                'NEW LOOK UNLOCKED',
                                style: SigType.label.copyWith(color: p.gold),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                widget.item.name.toUpperCase(),
                                style: SigType.headline.copyWith(
                                  color: p.textOnTray,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'EQUIPPED',
                                style: SigType.label.copyWith(
                                  color: p.textOnTray,
                                ),
                              ),
                              const SizedBox(height: 18),
                              SizedBox(
                                width: 220,
                                child: SigButton(
                                  palette: p,
                                  label: 'GREAT',
                                  onPressed: widget.onDone,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Soft turning light rays behind a reward.
class _Rays extends CustomPainter {
  _Rays({required this.colour, required this.turn, required this.strength});

  final Color colour;
  final double turn;
  final double strength;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    canvas.drawCircle(
      c,
      r * 0.75,
      Paint()
        ..shader = RadialGradient(
          colors: [
            colour.withValues(alpha: 0.45 * strength),
            colour.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: c, radius: r * 0.75)),
    );
    const rays = 12;
    for (var i = 0; i < rays; i++) {
      final a = turn + i * 2 * math.pi / rays;
      final path = Path()
        ..moveTo(c.dx, c.dy)
        ..lineTo(c.dx + r * math.cos(a - 0.09), c.dy + r * math.sin(a - 0.09))
        ..lineTo(c.dx + r * math.cos(a + 0.09), c.dy + r * math.sin(a + 0.09))
        ..close();
      canvas.drawPath(
        path,
        Paint()..color = colour.withValues(alpha: 0.16 * strength),
      );
    }
  }

  @override
  bool shouldRepaint(_Rays old) =>
      old.turn != turn || old.strength != strength || old.colour != colour;
}
