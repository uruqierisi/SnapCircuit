import 'package:flutter/material.dart';
import 'package:snap_circuit/design_lab/concept.dart';

/// Screen background of a concept: brushed graphite or warm concrete (A),
/// midnight dot-grid with an energy glow (B), a clean soft gradient (C).
class LabBackdrop extends StatelessWidget {
  const LabBackdrop({required this.look, required this.child, super.key});

  final LabLook look;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = look.palette;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [p.backgroundTop, p.backgroundBottom],
        ),
      ),
      child: CustomPaint(painter: _Texture(look), child: child),
    );
  }
}

class _Texture extends CustomPainter {
  _Texture(this.look);

  final LabLook look;

  @override
  void paint(Canvas canvas, Size size) {
    final p = look.palette;
    switch (look.concept) {
      case ConceptId.industrial:
        final line = Paint()
          ..color = p.text.withValues(alpha: look.dark ? 0.025 : 0.03)
          ..strokeWidth = 1;
        for (var y = 0.0; y < size.height; y += 3) {
          canvas.drawLine(Offset(0, y), Offset(size.width, y), line);
        }
      case ConceptId.neon:
        final dot = Paint()
          ..color = p.accent.withValues(alpha: look.dark ? 0.09 : 0.12);
        const step = 22.0;
        for (var y = step / 2; y < size.height; y += step) {
          for (var x = step / 2; x < size.width; x += step) {
            canvas.drawCircle(Offset(x, y), 1, dot);
          }
        }
        canvas.drawCircle(
          Offset(size.width / 2, size.height * 0.42),
          size.width * 0.75,
          Paint()
            ..shader =
                RadialGradient(
                  colors: [
                    p.accent.withValues(alpha: look.dark ? 0.12 : 0.08),
                    p.accent.withValues(alpha: 0),
                  ],
                ).createShader(
                  Rect.fromCircle(
                    center: Offset(size.width / 2, size.height * 0.42),
                    radius: size.width * 0.75,
                  ),
                ),
        );
      case ConceptId.modern:
        canvas.drawCircle(
          Offset(size.width / 2, size.height * 0.4),
          size.width * 0.8,
          Paint()
            ..shader =
                RadialGradient(
                  colors: [
                    p.trayHighlight.withValues(alpha: look.dark ? 0.08 : 0.6),
                    p.trayHighlight.withValues(alpha: 0),
                  ],
                ).createShader(
                  Rect.fromCircle(
                    center: Offset(size.width / 2, size.height * 0.4),
                    radius: size.width * 0.8,
                  ),
                ),
        );
    }
  }

  @override
  bool shouldRepaint(_Texture old) => old.look != look;
}
