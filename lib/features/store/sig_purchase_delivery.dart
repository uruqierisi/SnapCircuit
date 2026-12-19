import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/features/rewards/reward_art.dart';
import 'package:snap_circuit/features/rewards/sig_reward_fan.dart';
import 'package:snap_circuit/game/progression/reward_delta.dart';
import 'package:snap_circuit/services/audio/sig_feedback.dart';
import 'package:snap_circuit/shared/signature/sig_ohmi_actor.dart';

/// One inventory counter the delivery updates ("UNDO 0 → 3").
typedef DeliveryCount = ({String label, int from, int to});

/// The Workshop's delivery for a purchase that is already paid and saved
/// (Phase 18C): the delivery machine powers on, the items roll out of its
/// hatch one by one, Ohmi presents them, PURCHASE SUCCESSFUL, and the
/// inventory counters roll from what the player had to what they have
/// now. About two seconds; a tap finishes it at once. Nothing here
/// grants or charges anything.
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
  transitionBuilder: (_, a, _, child) => FadeTransition(
    opacity: a,
    child: ScaleTransition(
      scale: Tween(
        begin: 0.92,
        end: 1.0,
      ).animate(CurvedAnimation(parent: a, curve: Curves.easeOutBack)),
      child: child,
    ),
  ),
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

  /// Machine on → items out → title → counters (fractions of the run).
  static const double itemsFrom = 0.16;
  static const double itemsTo = 0.55;
  static const double titleAt = 0.5;
  static const double countsAt = 0.62;

  @override
  State<SigPurchaseDelivery> createState() => _SigPurchaseDeliveryState();
}

class _SigPurchaseDeliveryState extends State<SigPurchaseDelivery>
    with SingleTickerProviderStateMixin {
  late final AnimationController _run = AnimationController(
    vsync: this,
    duration: SigMotion.purchaseDelivery,
  );
  final GlobalKey _hatch = GlobalKey();
  int _announced = 0;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _run.addListener(_cue);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (MediaQuery.disableAnimationsOf(context)) {
        _announced = widget.lines.length;
        _run.value = 1;
      }
      unawaited(_run.forward().then((_) => _finish()));
    });
  }

  @override
  void dispose() {
    _run.dispose();
    super.dispose();
  }

  double get _items =>
      ((_run.value - SigPurchaseDelivery.itemsFrom) /
              (SigPurchaseDelivery.itemsTo - SigPurchaseDelivery.itemsFrom))
          .clamp(0.0, 1.0);

  void _cue() {
    final n = widget.lines.length;
    while (_announced < n && SigRewardFan.itemK(_items, _announced, n) > 0) {
      _announced++;
      widget.feedback.play(SigSound.rewardReveal);
    }
  }

  Future<void> _finish() async {
    if (_done || !mounted) return;
    _done = true;
    widget.feedback.play(SigSound.collect);
    widget.onDone();
  }

  void _tap() {
    // Skips to the end; setting the value stops the run, whose future
    // then never completes, so finish here (once).
    _announced = widget.lines.length;
    _run.value = 1;
    unawaited(_finish());
  }

  @override
  Widget build(BuildContext context) {
    const p = SignaturePalette.darkMode;
    final still = MediaQuery.disableAnimationsOf(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _tap,
      child: Material(
        type: MaterialType.transparency,
        child: Center(
          child: AnimatedBuilder(
            animation: _run,
            builder: (context, _) => _panel(p, still),
          ),
        ),
      ),
    );
  }

  Widget _panel(SignaturePalette p, bool still) {
    final t = _run.value;
    final power = (t / SigPurchaseDelivery.itemsFrom).clamp(0.0, 1.0);
    final title = ((t - SigPurchaseDelivery.titleAt) / 0.12).clamp(0.0, 1.0);
    final counts = ((t - SigPurchaseDelivery.countsAt) / 0.25).clamp(0.0, 1.0);
    return SizedBox(
      width: 330,
      height: 430,
      child: LayoutBuilder(
        builder: (context, box) {
          const machine = 150.0;
          final hatch = Offset(
            box.maxWidth / 2 + machine * 0.22,
            26 + machine * 0.72,
          );
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                top: 60,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [p.surfaceHigh, p.backgroundTop],
                    ),
                    borderRadius: BorderRadius.circular(SigRadii.sheet),
                    border: Border.all(color: p.gold, width: 2),
                  ),
                ),
              ),
              // The machine powering on: a pulse of light behind it.
              Positioned(
                left: box.maxWidth / 2 - machine * 0.9,
                top: 26 - machine * 0.4,
                width: machine * 1.8,
                height: machine * 1.8,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        p
                            .energyOf(0)
                            .withValues(
                              alpha:
                                  0.45 * power * (0.8 + 0.2 * math.sin(t * 30)),
                            ),
                        p.energyOf(0).withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                key: _hatch,
                left: box.maxWidth / 2 - machine / 2,
                top: 0,
                width: machine,
                height: machine,
                child: Transform.scale(
                  scale: 1 + 0.04 * math.sin(power * math.pi),
                  child: Image(
                    image: ResizeImage(
                      AssetImage(ArtAssets.store('delivery_machine')),
                      width: 384,
                    ),
                    filterQuality: FilterQuality.medium,
                  ),
                ),
              ),
              Positioned.fill(
                child: SigRewardFan(
                  lines: widget.lines,
                  origin: hatch,
                  area: Rect.fromLTWH(70, 168, box.maxWidth - 90, 130),
                  k: _items,
                  time: t * 4,
                  maxItem: 84,
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                top: 300,
                child: Opacity(
                  opacity: title,
                  child: Transform.scale(
                    scale: 0.8 + 0.2 * Curves.easeOutBack.transform(title),
                    child: Text(
                      'PURCHASE SUCCESSFUL',
                      textAlign: TextAlign.center,
                      style: SigType.headline.copyWith(
                        color: p.gold,
                        fontSize: 24,
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 104,
                right: 20,
                top: 340,
                child: Opacity(
                  opacity: math.min(1, counts * 3),
                  child: Column(
                    children: [
                      for (final c in widget.counts)
                        _Counter(count: c, k: counts),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: -6,
                bottom: -6,
                child: ExcludeSemantics(
                  child: SigOhmiActor(
                    act: t < SigPurchaseDelivery.titleAt
                        ? OhmiAct.watch
                        : OhmiAct.present,
                    height: 104,
                    time: t * 2.2,
                    look: const Offset(0.8, -0.7),
                    still: still,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Counter extends StatelessWidget {
  const _Counter({required this.count, required this.k});

  final DeliveryCount count;
  final double k;

  @override
  Widget build(BuildContext context) {
    const p = SignaturePalette.darkMode;
    final c = count;
    final now = (c.from + (c.to - c.from) * Curves.easeOut.transform(k))
        .round();
    return Semantics(
      container: true,
      label: '${c.label} now ${c.to}',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          children: [
            Text(c.label, style: SigType.label.copyWith(color: p.textMuted)),
            const Spacer(),
            Text(
              '${c.from}',
              style: SigType.counter.copyWith(color: p.textMuted, fontSize: 16),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Icon(Icons.arrow_forward_rounded, size: 16, color: p.gold),
            ),
            Text(
              '$now',
              style: SigType.counter.copyWith(color: p.text, fontSize: 20),
            ),
          ],
        ),
      ),
    );
  }
}

/// The counters a purchase updates, from the saved states.
List<DeliveryCount> deliveryCounts(
  List<RewardLine> lines, {
  required int Function(RewardLine line) before,
  required int Function(RewardLine line) after,
}) => [
  for (final l in lines)
    if (l is! CoinsLine)
      (label: RewardArt.label(l), from: before(l), to: after(l)),
];
