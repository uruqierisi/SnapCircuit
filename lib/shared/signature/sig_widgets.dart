import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/game/board/sig_device_art.dart';
import 'package:snap_circuit/shared/signature/sig_icons.dart';
import 'package:snap_circuit/shared/signature/sig_ink.dart';

export 'package:snap_circuit/shared/signature/sig_button.dart';

/// One Concept D device drawn as a widget (HUD, cards, galleries).
class SigDeviceView extends StatelessWidget {
  const SigDeviceView({
    required this.palette,
    required this.state,
    required this.size,
    super.key,
  });

  final SignaturePalette palette;
  final SigDeviceState state;
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label: '${state.device.label}, ${state.lit > 0.5 ? 'powered' : 'off'}',
    child: SizedBox.square(
      dimension: size * 1.3,
      child: CustomPaint(
        painter: _DevicePainter(
          palette,
          state,
          MediaQuery.devicePixelRatioOf(context),
        ),
      ),
    ),
  );
}

class _DevicePainter extends CustomPainter {
  _DevicePainter(this.p, this.s, this.ratio);

  final SignaturePalette p;
  final SigDeviceState s;
  final double ratio;

  @override
  void paint(Canvas canvas, Size size) {
    // Live drawing: a widget-scoped raster cache would outlive its images.
    SigDeviceArt.draw(
      canvas,
      size.center(Offset.zero),
      size.shortestSide / 2.6,
      s,
      p,
    );
  }

  @override
  bool shouldRepaint(_DevicePainter old) =>
      // Time only matters while the device moves (Phase 18D Part 2: an
      // idle HUD then stays one still raster).
      ((s.animated || old.s.animated) && old.s.time != s.time) ||
      old.s.lit != s.lit ||
      old.p != p ||
      old.s.device != s.device ||
      old.s.channel != s.channel ||
      old.s.badge != s.badge ||
      old.s.facing != s.facing ||
      old.s.wrong != s.wrong ||
      old.s.highlight != s.highlight ||
      old.s.celebrate != s.celebrate;
}

/// A coin and an amount, without a container.
class SigCoinCount extends StatelessWidget {
  const SigCoinCount({
    required this.palette,
    required this.amount,
    this.size = 26,
    this.prefix = '',
    super.key,
  });

  final SignaturePalette palette;
  final int amount;
  final double size;
  final String prefix;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$prefix$amount coins',
    excludeSemantics: true,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SigArt(
          size: size,
          look: palette,
          draw: (c) => SigIcons.coin(c, palette),
        ),
        const SizedBox(width: 5),
        Text(
          '$prefix$amount',
          style: SigType.counter.copyWith(
            color: palette.text,
            fontSize: size * 0.85,
          ),
        ),
      ],
    ),
  );
}

/// Rebuilds [builder] every frame with the elapsed seconds (galleries and
/// menus that animate devices).
class SigClock extends StatefulWidget {
  const SigClock({required this.builder, super.key});

  final Widget Function(BuildContext context, double time) builder;

  @override
  State<SigClock> createState() => _SigClockState();
}

class _SigClockState extends State<SigClock>
    with SingleTickerProviderStateMixin {
  final ValueNotifier<double> _time = ValueNotifier(0);
  late final Ticker _ticker = createTicker(
    (e) => _time.value = e.inMicroseconds / 1e6,
  );

  @override
  void initState() {
    super.initState();
    _ticker.start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<double>(
    valueListenable: _time,
    builder: (context, t, _) => widget.builder(context, t),
  );
}

/// A section heading in previews: condensed caps with a short accent bar.
class SigHeading extends StatelessWidget {
  const SigHeading({required this.palette, required this.text, super.key});

  final SignaturePalette palette;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        width: 4,
        height: 18,
        decoration: BoxDecoration(
          color: palette.accent,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
      const SizedBox(width: 8),
      Flexible(
        child: Text(
          text,
          style: SigType.counter.copyWith(color: palette.text, fontSize: 20),
        ),
      ),
    ],
  );
}

/// Lays [child] out at the full width divided by [scale] and [height], then
/// scales it uniformly by [scale]: the whole control grows, proportions
/// and hit areas included.
class SigScaled extends StatelessWidget {
  const SigScaled({
    required this.scale,
    required this.height,
    required this.child,
    super.key,
  });

  final double scale;
  final double height;
  final Widget child;

  /// Narrowest width the chrome is laid out at; narrower screens shrink it
  /// uniformly instead of clipping labels.
  static const double minWidth = 380;

  /// Widest layout width: large screens keep the chrome's proportions and
  /// centre it rather than stretching sockets and gaps.
  static const double maxWidth = 460;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final k = scale < box.maxWidth / minWidth
          ? scale
          : box.maxWidth / minWidth;
      final inner = box.maxWidth / k > maxWidth ? maxWidth : box.maxWidth / k;
      return SizedBox(
        width: box.maxWidth,
        height: height * k,
        child: Center(
          child: SizedBox(
            width: inner * k,
            height: height * k,
            child: FittedBox(
              fit: BoxFit.fill,
              child: SizedBox(width: inner, height: height, child: child),
            ),
          ),
        ),
      );
    },
  );
}
