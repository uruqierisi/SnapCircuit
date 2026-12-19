import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/app/theme/tokens/dimensions.dart';
import 'package:snap_circuit/features/rewards/reward_art.dart';
import 'package:snap_circuit/features/rewards/scene_frame.dart';
import 'package:snap_circuit/features/store/delivery_counter.dart';
import 'package:snap_circuit/features/store/delivery_stage.dart';
import 'package:snap_circuit/features/store/delivery_units.dart';
import 'package:snap_circuit/game/progression/reward_delta.dart';
import 'package:snap_circuit/services/audio/sig_feedback.dart';
import 'package:snap_circuit/shared/signature/sig_ohmi_actor.dart';

export 'package:snap_circuit/features/store/delivery_units.dart';

/// The Workshop's delivery for a purchase that is already paid and saved
/// (Phase 18C, reworked in Part 2): on the workshop counter the delivery
/// machine powers on, its conveyor runs and the items roll out one by one
/// onto the counter, each ticking its inventory counter up (0 → 1 → 2 →
/// 3); then PURCHASE SUCCESSFUL and Ohmi celebrates. About two seconds; a
/// tap finishes it at once. Nothing here grants or charges anything.
Future<void> showPurchaseDelivery(
  BuildContext context, {
  required List<RewardLine> lines,
  required List<DeliveryCount> counts,
  SigFeedback feedback = const SigFeedbackSilent(),
}) => showGeneralDialog<void>(
  context: context,
  barrierDismissible: false,
  barrierColor: SignaturePalette.darkMode.scrim,
  transitionDuration: SigMotion.panelIn,
  pageBuilder: (dialog, _, _) => SigPurchaseDelivery(
    lines: lines,
    counts: counts,
    feedback: feedback,
    onDone: () => Navigator.of(dialog).pop(),
  ),
  transitionBuilder: (_, a, _, child) =>
      FadeTransition(opacity: a, child: child),
);

class SigPurchaseDelivery extends StatefulWidget {
  const SigPurchaseDelivery({
    required this.lines,
    required this.counts,
    required this.onDone,
    this.feedback = const SigFeedbackSilent(),
    super.key,
  });

  final List<RewardLine> lines;
  final List<DeliveryCount> counts;
  final VoidCallback onDone;
  final SigFeedback feedback;

  /// Machine on, then the units leave the hatch from [itemsFrom]; each
  /// takes [travel] to reach the counter; the last lands by [itemsTo].
  static const double itemsFrom = 0.14;
  static const double itemsTo = 0.68;
  static const double travel = 0.14;
  static const double titleAt = 0.66;

  /// When unit [i] of [n] leaves the hatch (fraction of the run).
  static double leaves(int i, int n) => n <= 1
      ? itemsFrom
      : itemsFrom + (itemsTo - travel - itemsFrom) * i / (n - 1);

  /// Its progress from hatch (0) to its place on the counter (1).
  static double unitK(double t, int i, int n) =>
      ((t - leaves(i, n)) / travel).clamp(0.0, 1.0);

  /// The run's length: a little longer for more items.
  static Duration durationFor(int units) => Duration(
    milliseconds:
        (SigMotion.purchaseDelivery.inMilliseconds + 160 * (units - 3)).clamp(
          1800,
          2700,
        ),
  );

  @override
  State<SigPurchaseDelivery> createState() => _SigPurchaseDeliveryState();
}

class _SigPurchaseDeliveryState extends State<SigPurchaseDelivery>
    with SingleTickerProviderStateMixin {
  late final List<DeliveryUnit> _units = deliveryUnits(widget.lines);
  late final AnimationController _run = AnimationController(
    vsync: this,
    duration: SigPurchaseDelivery.durationFor(_units.length),
  );
  int _arrived = 0;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _run.addListener(_cue);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (MediaQuery.disableAnimationsOf(context)) {
        _arrived = _units.length;
        _run.value = 1;
      }
      widget.feedback.play(SigSound.deliveryBelt);
      unawaited(_run.forward().then((_) => _hold()));
    });
  }

  /// Lets the success moment read before returning on its own.
  Timer? _holdTimer;
  void _hold() {
    if (_done || !mounted) return;
    _holdTimer = Timer(SigMotion.deliveryHold, () => unawaited(_finish()));
  }

  @override
  void dispose() {
    _holdTimer?.cancel();
    _run.dispose();
    super.dispose();
  }

  /// One cue per item as it lands on the counter.
  void _cue() {
    final n = _units.length;
    while (_arrived < n &&
        SigPurchaseDelivery.unitK(_run.value, _arrived, n) >= 1) {
      _arrived++;
      widget.feedback.play(SigSound.rewardReveal);
    }
  }

  Future<void> _finish() async {
    if (_done || !mounted) return;
    _done = true;
    _holdTimer?.cancel();
    widget.feedback.play(SigSound.collect);
    widget.onDone();
  }

  void _tap() {
    // Skips to the end; setting the value stops the run, whose future
    // then never completes, so finish here (once).
    _arrived = _units.length;
    _run.value = 1;
    unawaited(_finish());
  }

  /// How many units of line [line] are on the counter at [t].
  int _landed(int line, double t) {
    var n = 0;
    for (final (i, u) in _units.indexed) {
      if (u.line == line &&
          SigPurchaseDelivery.unitK(t, i, _units.length) >= 1) {
        n++;
      }
    }
    return n;
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _tap,
      child: Material(
        color: SignaturePalette.darkMode.backgroundTop,
        child: AnimatedBuilder(
          animation: _run,
          builder: (context, _) => LayoutBuilder(
            builder: (context, box) => _scene(box.biggest, still),
          ),
        ),
      ),
    );
  }

  Widget _scene(Size size, bool still) {
    const p = SignaturePalette.darkMode;
    final t = _run.value;
    final l = DeliveryLayout.of(size, _units.length);
    final title = ((t - SigPurchaseDelivery.titleAt) / 0.12).clamp(0.0, 1.0);
    final pad = MediaQuery.paddingOf(context);
    final ohmi = math.min(150.0, size.height * 0.2);
    return Stack(
      children: [
        Positioned.fill(
          child: SceneBackdrop(
            scene: 'store_workshop',
            aspect: SceneFixtures.workshopAspect,
            top: 0.2,
            bottom: 0.9,
            placed: l.art,
          ),
        ),
        Positioned.fill(
          child: CustomPaint(
            painter: DeliveryStagePainter(
              layout: l,
              t: t,
              colour: p.energyOf(0),
              shadow: p.shadow,
            ),
          ),
        ),
        Positioned.fromRect(
          rect: l.machine,
          child: Image(
            image: ResizeImage(
              AssetImage(ArtAssets.store('delivery_machine')),
              width: 384,
            ),
            filterQuality: FilterQuality.medium,
          ),
        ),
        for (final (i, u) in _units.indexed) _unit(l, u, i, t),
        Positioned(
          left: Space.sm,
          right: Space.lg,
          top: l.counterY + l.item * 1.15,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ExcludeSemantics(
                child: SigOhmiActor(
                  act: t < SigPurchaseDelivery.itemsFrom
                      ? OhmiAct.operate
                      : t < SigPurchaseDelivery.titleAt
                      ? OhmiAct.watch
                      : OhmiAct.celebrate,
                  height: ohmi,
                  time: t * 2.4,
                  look: const Offset(0.8, -0.6),
                  still: still,
                ),
              ),
              const SizedBox(width: Space.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: Space.md),
                    Opacity(
                      opacity: title,
                      child: Text(
                        'PURCHASE SUCCESSFUL',
                        maxLines: 2,
                        style: SigType.headline.copyWith(
                          color: p.gold,
                          fontSize: 30,
                          height: 1.0,
                          shadows: [Shadow(color: p.shadow, blurRadius: 10)],
                        ),
                      ),
                    ),
                    const SizedBox(height: Space.md),
                    for (final c in widget.counts)
                      DeliveryCounter(
                        count: c,
                        shown: deliveryShown(
                          c,
                          _landed(c.line, t),
                          _units.where((u) => u.line == c.line).length,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: pad.bottom + Space.lg,
          child: Opacity(
            opacity: title,
            child: Text(
              'TAP TO CONTINUE',
              textAlign: TextAlign.center,
              style: SigType.label.copyWith(color: p.textMuted, fontSize: 12),
            ),
          ),
        ),
      ],
    );
  }

  /// Unit [i] riding the belt out of the hatch, then hopping to its
  /// place on the counter with a small bounce.
  Widget _unit(DeliveryLayout l, DeliveryUnit u, int i, double t) {
    final k = SigPurchaseDelivery.unitK(t, i, _units.length);
    if (k <= 0) return const SizedBox.shrink();
    final slot = l.slot(i);
    final belt = Curves.easeOut.transform((k / 0.4).clamp(0.0, 1.0));
    final hop = Curves.easeInOut.transform(((k - 0.4) / 0.6).clamp(0.0, 1.0));
    final onBelt = Offset.lerp(l.hatch, l.beltEnd, belt) ?? l.beltEnd;
    final c = Offset.lerp(onBelt, slot, hop) ?? slot;
    final arc = math.sin(math.pi * hop) * l.item * 0.55;
    final scale = 0.55 + 0.45 * hop;
    final s = l.item * scale;
    return Positioned(
      left: c.dx - s / 2,
      top: c.dy - s - arc,
      width: s,
      height: s,
      child: Image(
        image: RewardArt.image(u.reward),
        filterQuality: FilterQuality.medium,
      ),
    );
  }
}
