import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/features/rewards/scene_frame.dart';

/// The product on display: a lit corner of the workshop with the
/// product bobbing on its pedestal and its name on a plate.
class SigConfirmStage extends StatelessWidget {
  const SigConfirmStage({
    required this.palette,
    required this.art,
    required this.title,
    required this.tag,
    required this.short,
    super.key,
  });

  final SignaturePalette palette;
  final Widget? art;
  final String title;
  final String tag;
  final bool short;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    const ink = SignaturePalette.darkMode;
    return ClipRRect(
      borderRadius: BorderRadius.circular(SigRadii.panel),
      child: SizedBox(
        height: 176,
        child: Stack(
          children: [
            const Positioned.fill(
              child: SceneBackdrop(
                scene: 'store_workshop',
                aspect: 1.5,
                top: 0.3,
                bottom: 0.7,
                dim: 0.35,
              ),
            ),
            // A spotlight from the workshop lamp onto the product, the
            // rest of the room pulled into shadow (Part 2 §6B).
            Positioned.fill(
              child: CustomPaint(
                painter: _Spotlight(light: ink.gold, shade: ink.backgroundTop),
              ),
            ),
            Positioned(
              left: 10,
              top: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: ink.surface.withValues(alpha: 0.88),
                  borderRadius: BorderRadius.circular(SigRadii.chip),
                ),
                child: Text(
                  tag,
                  style: SigType.label.copyWith(
                    color: short ? ink.danger : ink.gold,
                    letterSpacing: 1.5,
                  ),
                ),
              ),
            ),
            if (art case final a?)
              Align(
                alignment: const Alignment(0, -0.25),
                child: SigConfirmPedestal(palette: p, child: a),
              ),
            Positioned(
              left: 16,
              right: 16,
              bottom: 10,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: ink.surface.withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(SigRadii.chip),
                    border: Border.all(color: ink.gold, width: 1.5),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      title.toUpperCase(),
                      maxLines: 1,
                      style: SigType.headline.copyWith(
                        color: ink.text,
                        fontSize: 26,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Spotlight extends CustomPainter {
  const _Spotlight({required this.light, required this.shade});

  final Color light;
  final Color shade;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(0, -0.2),
          radius: 0.95,
          colors: [shade.withValues(alpha: 0), shade.withValues(alpha: 0.6)],
          stops: const [0.35, 1],
        ).createShader(rect),
    );
    final cone = Path()
      ..moveTo(w * 0.44, 0)
      ..lineTo(w * 0.56, 0)
      ..lineTo(w * 0.72, h * 0.78)
      ..lineTo(w * 0.28, h * 0.78)
      ..close();
    canvas.drawPath(
      cone,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [light.withValues(alpha: 0.22), light.withValues(alpha: 0)],
        ).createShader(rect)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );
  }

  @override
  bool shouldRepaint(_Spotlight old) =>
      old.light != light || old.shade != shade;
}

/// The transaction, set apart like a receipt.
class SigReceipt extends StatelessWidget {
  const SigReceipt({required this.palette, required this.children, super.key});

  final SignaturePalette palette;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
    decoration: BoxDecoration(
      color: palette.surfaceHigh,
      borderRadius: BorderRadius.circular(SigRadii.chip),
      border: Border.all(color: palette.surfaceEdge, width: 1.5),
    ),
    child: Column(children: children),
  );
}

/// The product on a lit energy pedestal: a soft disc of light under it
/// and a slow bob, so the thing being bought is the hero of the panel.
class SigConfirmPedestal extends StatefulWidget {
  const SigConfirmPedestal({
    required this.palette,
    required this.child,
    super.key,
  });

  final SignaturePalette palette;
  final Widget child;

  @override
  State<SigConfirmPedestal> createState() => _PedestalState();
}

class _PedestalState extends State<SigConfirmPedestal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _bob = AnimationController(
    vsync: this,
    duration: SigMotion.spinIdle,
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !MediaQuery.disableAnimationsOf(context)) {
        unawaited(_bob.repeat());
      }
    });
  }

  @override
  void dispose() {
    _bob.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    return SizedBox.square(
      dimension: 120,
      child: AnimatedBuilder(
        animation: _bob,
        builder: (context, child) {
          final y = math.sin(_bob.value * 2 * math.pi) * 3;
          return Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        p.energyOf(0).withValues(alpha: 0.38),
                        p.energyOf(0).withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
              // Contact shadow on the counter: tighter as the product dips.
              Positioned(
                bottom: 8,
                child: Container(
                  width: 70 + y * 2,
                  height: 12,
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.all(
                      Radius.elliptical(40, 6),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: p.shadow.withValues(alpha: 0.7),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                ),
              ),
              Transform.translate(offset: Offset(0, y), child: child),
            ],
          );
        },
        child: widget.child,
      ),
    );
  }
}
