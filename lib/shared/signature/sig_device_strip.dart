import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/game/board/sig_device_art.dart';
import 'package:snap_circuit/shared/signature/sig_device_strip_plan.dart';
import 'package:snap_circuit/shared/signature/sig_hud.dart';
import 'package:snap_circuit/shared/signature/sig_widgets.dart';

/// A row of a level's destination devices that always fits its width
/// (Phase 18B): used by the HUD objective, the victory panel and Out of
/// Moves. Every icon drawn is whole; devices that cannot be drawn at a
/// readable size are grouped (×n) or counted in a +N chip, never clipped
/// or dropped silently. See [SigDeviceStripPlan].
class SigDeviceStrip extends StatefulWidget {
  const SigDeviceStrip({
    required this.palette,
    required this.goals,
    this.preferred = 54,
    this.minimum = 34,
    this.gap = 2,
    this.time = 0,
    this.forceLit = false,
    this.checks = false,
    this.dimOff = false,
    this.channelBadges = false,
    this.alignment = MainAxisAlignment.start,
    super.key,
  });

  final SignaturePalette palette;
  final List<SigGoal> goals;

  /// Preferred and minimum side of each icon's box (the drawn device is
  /// [SigDeviceView] at box / 1.3).
  final double preferred;
  final double minimum;
  final double gap;
  final double time;

  /// Every device drawn powered (victory).
  final bool forceLit;

  /// A tick on powered devices (HUD).
  final bool checks;

  /// Unpowered devices drawn faded (Out of Moves).
  final bool dimOff;

  /// Channel badges on the art (levels with several channels).
  final bool channelBadges;
  final MainAxisAlignment alignment;

  /// Prefix of each drawn icon's key (tests measure the icons).
  static const String iconKeyPrefix = 'sig-device-strip-icon-';

  /// The key that makes two goals identical for grouping.
  static (Object, int, bool) keyOf(SigGoal g) =>
      (g.device, g.channel, g.powered);

  /// Whether [a] and [b] lay out and draw the same apart from [time].
  static bool sameLayout(SigDeviceStrip a, SigDeviceStrip b) =>
      a.palette == b.palette &&
      listEquals(a.goals, b.goals) &&
      a.preferred == b.preferred &&
      a.minimum == b.minimum &&
      a.gap == b.gap &&
      a.forceLit == b.forceLit &&
      a.checks == b.checks &&
      a.dimOff == b.dimOff &&
      a.channelBadges == b.channelBadges &&
      a.alignment == b.alignment;

  @override
  State<SigDeviceStrip> createState() => _SigDeviceStripState();
}

/// Keeps one [LayoutBuilder] while only [SigDeviceStrip.time] changes
/// (Phase 18D Part 2): a rebuilt `LayoutBuilder` always lays out and
/// repaints again, which kept the HUD from ever being one still raster.
/// The icons follow the time through a notifier instead.
class _SigDeviceStripState extends State<SigDeviceStrip> {
  late final ValueNotifier<double> _time = ValueNotifier(widget.time);
  Widget? _strip;

  SignaturePalette get palette => widget.palette;
  List<SigGoal> get goals => widget.goals;
  double get gap => widget.gap;
  bool get forceLit => widget.forceLit;
  bool get checks => widget.checks;
  bool get dimOff => widget.dimOff;
  bool get channelBadges => widget.channelBadges;

  @override
  void didUpdateWidget(SigDeviceStrip old) {
    super.didUpdateWidget(old);
    _time.value = widget.time;
    if (!SigDeviceStrip.sameLayout(old, widget)) _strip = null;
  }

  @override
  void dispose() {
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _strip ??= LayoutBuilder(
    builder: (context, constraints) {
      final plan = SigDeviceStripPlan.fit(
        keys: [for (final g in goals) SigDeviceStrip.keyOf(g)],
        maxWidth: constraints.maxWidth,
        preferred: widget.preferred,
        minimum: widget.minimum,
        gap: gap,
      );
      return Row(
        mainAxisAlignment: widget.alignment,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (i, e) in plan.groups.indexed) ...[
            if (i > 0) SizedBox(width: gap),
            _icon(i, goals[e.index], e.count, plan.box),
          ],
          if (plan.hidden > 0) ...[
            if (plan.groups.isNotEmpty) SizedBox(width: gap),
            _MoreChip(palette: palette, hidden: plan.hidden, height: plan.box),
          ],
        ],
      );
    },
  );

  Widget _icon(int slot, SigGoal g, int count, double box) {
    final lit = forceLit || g.powered;
    final view = ValueListenableBuilder<double>(
      valueListenable: _time,
      builder: (_, time, _) => SigDeviceView(
        palette: palette,
        size: box / 1.3,
        state: SigDeviceState(
          device: g.device,
          channel: g.channel,
          lit: lit ? 1 : 0,
          time: time,
          badge: channelBadges,
        ),
      ),
    );
    return SizedBox.square(
      key: ValueKey('${SigDeviceStrip.iconKeyPrefix}$slot'),
      dimension: box,
      child: Stack(
        children: [
          Positioned.fill(
            child: dimOff && !lit ? Opacity(opacity: 0.6, child: view) : view,
          ),
          if (checks && g.powered)
            Positioned(right: 0, top: 0, child: _Check(palette: palette)),
          if (count > 1)
            Positioned(
              right: 0,
              bottom: 0,
              child: _Count(palette: palette, count: count),
            ),
        ],
      ),
    );
  }
}

class _MoreChip extends StatelessWidget {
  const _MoreChip({
    required this.palette,
    required this.hidden,
    required this.height,
  });

  final SignaturePalette palette;
  final int hidden;
  final double height;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$hidden more devices',
    excludeSemantics: true,
    child: SizedBox(
      key: const ValueKey('sig-device-strip-more'),
      width: SigDeviceStripPlan.chipWidth,
      height: height,
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
          decoration: BoxDecoration(
            color: palette.surfaceHigh,
            borderRadius: BorderRadius.circular(SigRadii.chip),
          ),
          child: FittedBox(
            child: Text(
              '+$hidden',
              style: SigType.label.copyWith(color: palette.text),
            ),
          ),
        ),
      ),
    ),
  );
}

class _Count extends StatelessWidget {
  const _Count({required this.palette, required this.count});

  final SignaturePalette palette;
  final int count;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 4),
    decoration: BoxDecoration(
      color: palette.text,
      borderRadius: BorderRadius.circular(SigRadii.chip),
    ),
    child: Text(
      '×$count',
      style: SigType.label.copyWith(color: palette.surface, fontSize: 10),
    ),
  );
}

class _Check extends StatelessWidget {
  const _Check({required this.palette});

  final SignaturePalette palette;

  @override
  Widget build(BuildContext context) => Container(
    width: 16,
    height: 16,
    decoration: BoxDecoration(
      color: palette.success,
      shape: BoxShape.circle,
      border: Border.all(color: palette.surface, width: 2),
    ),
    child: CustomPaint(painter: _Tick(palette.onAccent)),
  );
}

class _Tick extends CustomPainter {
  _Tick(this.colour);

  final Color colour;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.24, w * 0.52)
        ..lineTo(w * 0.43, w * 0.7)
        ..lineTo(w * 0.76, w * 0.32),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.16
        ..strokeCap = StrokeCap.round
        ..color = colour,
    );
  }

  @override
  bool shouldRepaint(_Tick old) => old.colour != colour;
}
