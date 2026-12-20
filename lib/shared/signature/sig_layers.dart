import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/shared/signature/sig_icons.dart';

/// Concept D background: a clean gradient with a faint printed-circuit
/// trace pattern in the lower half. Static, painted once per size.
/// The illustrated day or night sky of Home behind a screen (Phase 18.7),
/// under a veil of the palette background so text and cards keep their
/// contrast. Night follows the palette, not the clock.
class SigSkyBackdrop extends StatelessWidget {
  const SigSkyBackdrop({required this.palette, super.key});

  final SignaturePalette palette;

  /// Share of the background colour laid over the sky.
  static const double veil = 0.55;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: Stack(
      fit: StackFit.expand,
      children: [
        ColoredBox(color: palette.backgroundTop),
        Image.asset(
          palette.dark ? ArtAssets.skyNight : ArtAssets.skyDay,
          fit: BoxFit.cover,
          gaplessPlayback: true,
          errorBuilder: (_, _, _) => const SizedBox.shrink(),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                palette.backgroundTop.withValues(alpha: veil),
                palette.backgroundBottom.withValues(alpha: veil + 0.15),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

class SigBackdrop extends StatelessWidget {
  const SigBackdrop({required this.palette, super.key});

  final SignaturePalette palette;

  /// The decorative circuit traces of a backdrop of [size]: each a pad,
  /// a bend and an end pad, kept below the top 42 % (headers stay calm).
  static List<List<Offset>> traces(Size size) {
    const step = 46.0;
    final rows = (size.height / step).ceil();
    return [
      for (var i = 0; i < rows; i++)
        if (i * step + 20 >= size.height * 0.42 && ((i * 7919) % 13).isEven)
          _trace(i * step + 20, (i * 7919) % 13, size.width),
    ];
  }

  static List<Offset> _trace(double y, int seed, double width) {
    final x0 = (seed * 37.0) % (width * 0.6);
    final x1 = x0 + 60 + (seed * 23.0) % 120;
    return [Offset(x0, y), Offset(x1, y), Offset(x1 + 18, y + 18)];
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(painter: _BackdropPainter(palette), size: Size.infinite),
  );

  /// Paints the backdrop (gradient and dim traces) over [size].
  static void paintOn(Canvas canvas, Size size, SignaturePalette p) =>
      _BackdropPainter(p).paint(canvas, size);
}

class _BackdropPainter extends CustomPainter {
  _BackdropPainter(this.p);

  final SignaturePalette p;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [p.backgroundTop, p.backgroundTop, p.backgroundBottom],
          stops: const [0, 0.36, 1],
        ).createShader(rect),
    );
    final trace = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = (p.dark ? p.trayRim : p.surfaceEdge).withValues(
        alpha: p.dark ? 0.3 : 0.5,
      );
    final pad = Paint()..color = trace.color;
    for (final [a, b, c] in SigBackdrop.traces(size)) {
      canvas
        ..drawPath(
          Path()
            ..moveTo(a.dx, a.dy)
            ..lineTo(b.dx, b.dy)
            ..lineTo(c.dx, c.dy),
          trace,
        )
        ..drawCircle(a, 4, pad)
        ..drawCircle(c, 4, pad);
    }
  }

  @override
  bool shouldRepaint(_BackdropPainter old) => old.p != p;
}

/// Tutorial or booster instruction, floating in the board area so it never
/// moves the board.
class SigCaption extends StatelessWidget {
  const SigCaption({
    required this.palette,
    required this.text,
    this.accent,
    super.key,
  });

  final SignaturePalette palette;
  final String text;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: p.tray,
        borderRadius: BorderRadius.circular(SigRadii.panel),
        border: Border.all(color: accent ?? p.hint, width: 2),
        boxShadow: [
          BoxShadow(
            color: p.shadow,
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: SigType.body.copyWith(
          color: p.textOnTray,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// Marks a non-production preview (the booster tray in the lab).
class SigPreviewTag extends StatelessWidget {
  const SigPreviewTag({
    required this.palette,
    this.text = 'CONCEPT D · DESIGN PREVIEW · BOOSTER RULES NOT ACTIVE',
    this.colour,
    super.key,
  });

  final SignaturePalette palette;
  final String text;

  /// Tag fill; the warning colour by default.
  final Color? colour;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: colour ?? palette.warning,
      borderRadius: BorderRadius.circular(SigRadii.chip),
    ),
    child: Text(
      text,
      style: SigType.label.copyWith(color: palette.groove, fontSize: 9),
    ),
  );
}

/// Coins flying from the victory panel to the HUD coin counter.
class SigCoinFlight extends StatelessWidget {
  const SigCoinFlight({
    required this.palette,
    required this.k,
    required this.from,
    required this.to,
    this.count = 7,
    super.key,
  });

  final SignaturePalette palette;

  /// Flight progress 0…1.
  final double k;
  final Offset from;
  final Offset to;
  final int count;

  /// Fraction of coins that have arrived at [k].
  static double arrived(double k, int count) {
    var n = 0;
    for (var i = 0; i < count; i++) {
      if (_local(k, i, count) >= 1) n++;
    }
    return n / count;
  }

  static double _local(double k, int i, int count) =>
      ((k - i * 0.5 / count) / 0.5).clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: CustomPaint(
      size: Size.infinite,
      painter: _FlightPainter(palette, k, from, to, count),
    ),
  );
}

class _FlightPainter extends CustomPainter {
  _FlightPainter(this.p, this.k, this.from, this.to, this.count);

  final SignaturePalette p;
  final double k;
  final Offset from;
  final Offset to;
  final int count;

  @override
  void paint(Canvas canvas, Size size) {
    if (k <= 0 || k >= 1.0001) return;
    for (var i = 0; i < count; i++) {
      final local = SigCoinFlight._local(k, i, count);
      if (local <= 0 || local >= 1) continue;
      final e = Curves.easeInOutCubic.transform(local);
      final spread = (i - count / 2) * 14.0;
      final control = Offset(
        (from.dx + to.dx) / 2 + spread * 3,
        math.min(from.dy, to.dy) - 40,
      );
      final a = Offset.lerp(from + Offset(spread, 0), control, e) ?? from;
      final b = Offset.lerp(control, to, e) ?? to;
      final at = Offset.lerp(a, b, e) ?? to;
      final s = 13.0 * (1 - 0.35 * e);
      canvas
        ..save()
        ..translate(at.dx, at.dy)
        ..scale(s);
      SigIcons.coin(canvas, p, spin: (local * 2 + i * 0.3) % 1);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_FlightPainter old) => old.k != k;
}
