import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/tokens/dimensions.dart';
import 'package:snap_circuit/design_lab/art/concept_art.dart';
import 'package:snap_circuit/design_lab/art/glyphs.dart';
import 'package:snap_circuit/design_lab/concept.dart';
import 'package:snap_circuit/design_lab/ui/lab_hud.dart';
import 'package:snap_circuit/design_lab/ui/lab_kit.dart';

/// Level-complete card, docked at the bottom so the celebrating board stays
/// visible above it. Figures come from the caller (the real settlement).
class LabVictoryCard extends StatelessWidget {
  const LabVictoryCard({
    required this.look,
    required this.level,
    required this.stars,
    required this.movesUsed,
    required this.moveBudget,
    required this.reward,
    required this.devices,
    this.time = 0,
    this.onNext,
    this.onReplay,
    super.key,
  });

  final LabLook look;
  final int level;
  final int stars;
  final int movesUsed;
  final int moveBudget;
  final int reward;
  final List<HudDevice> devices;
  final double time;
  final VoidCallback? onNext;
  final VoidCallback? onReplay;

  @override
  Widget build(BuildContext context) {
    final p = look.palette;
    return _CardShell(
      look: look,
      accent: p.accent,
      kicker: 'LEVEL $level',
      title: 'LEVEL COMPLETE',
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (var i = 0; i < 3; i++)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: Space.xs),
                child: GlyphView(
                  look: look,
                  parts: Glyphs.icon(LabIcon.star),
                  size: i == 1 ? 58 : 46,
                  tint: i < stars
                      ? p.reward
                      : p.textMuted.withValues(alpha: 0.3),
                  emphasis: i < stars,
                ),
              ),
          ],
        ),
        const SizedBox(height: Space.sm),
        _DeviceRow(
          look: look,
          devices: devices,
          mood: DeviceMood.celebrate,
          time: time,
        ),
        const SizedBox(height: Space.md),
        Row(
          children: [
            _Stat(look: look, label: 'MOVES', value: '$movesUsed/$moveBudget'),
            const Spacer(),
            _CoinReward(look: look, amount: reward),
          ],
        ),
        const SizedBox(height: Space.md),
        Row(
          children: [
            Expanded(
              flex: 2,
              child: _Button(
                look: look,
                text: 'Replay',
                primary: false,
                onTap: onReplay,
              ),
            ),
            const SizedBox(width: Space.sm),
            Expanded(
              flex: 3,
              child: _Button(look: look, text: 'Next level', onTap: onNext),
            ),
          ],
        ),
      ],
    );
  }
}

/// Out-of-moves card with the accurate retry cost.
class LabFailureCard extends StatelessWidget {
  const LabFailureCard({
    required this.look,
    required this.devices,
    required this.lives,
    this.onRetry,
    super.key,
  });

  final LabLook look;
  final List<HudDevice> devices;

  /// Lives before the retry is paid.
  final int lives;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final p = look.palette;
    final powered = devices.where((d) => d.powered).length;
    return _CardShell(
      look: look,
      accent: p.danger,
      kicker: '$powered OF ${devices.length} DEVICES POWERED',
      title: 'OUT OF MOVES',
      children: [
        _DeviceRow(look: look, devices: devices, mood: DeviceMood.off),
        const SizedBox(height: Space.md),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            GlyphView(
              look: look,
              parts: Glyphs.icon(LabIcon.heart),
              size: 18,
              tint: p.danger,
            ),
            const SizedBox(width: Space.sm),
            Flexible(
              child: Text(
                'Retrying uses 1 life  ·  ${lives - 1} left',
                style: look.chrome.body.copyWith(color: p.text),
              ),
            ),
          ],
        ),
        const SizedBox(height: Space.md),
        _Button(
          look: look,
          text: 'Retry level',
          colour: p.danger,
          onTap: onRetry,
        ),
      ],
    );
  }
}

class _CardShell extends StatelessWidget {
  const _CardShell({
    required this.look,
    required this.accent,
    required this.kicker,
    required this.title,
    required this.children,
  });

  final LabLook look;
  final Color accent;
  final String kicker;
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final p = look.palette;
    final c = look.chrome;
    final radius = Radius.circular(c.cardRadius);
    final banded = look.concept != ConceptId.neon;
    final onBand = look.concept == ConceptId.industrial
        ? p.readoutText
        : p.onAccent;
    final band = look.concept == ConceptId.industrial ? p.readout : accent;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: Space.lg),
      decoration: look.card(),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(
              Space.lg,
              Space.md,
              Space.lg,
              Space.md,
            ),
            decoration: BoxDecoration(
              color: banded ? band : null,
              borderRadius: BorderRadius.only(
                topLeft: radius,
                topRight: radius,
              ),
              border: look.concept == ConceptId.industrial
                  ? Border(bottom: BorderSide(color: accent, width: 3))
                  : null,
            ),
            child: Column(
              children: [
                Text(
                  kicker,
                  style: look.labelStyle(
                    banded ? onBand.withValues(alpha: 0.8) : accent,
                  ),
                ),
                const SizedBox(height: Space.xs),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: look.glowing(c.title, banded ? onBand : accent),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              Space.lg,
              Space.md,
              Space.lg,
              Space.lg,
            ),
            child: Column(mainAxisSize: MainAxisSize.min, children: children),
          ),
        ],
      ),
    );
  }
}

class _DeviceRow extends StatelessWidget {
  const _DeviceRow({
    required this.look,
    required this.devices,
    required this.mood,
    this.time = 0,
  });

  final LabLook look;
  final List<HudDevice> devices;
  final DeviceMood mood;
  final double time;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.center,
    spacing: Space.sm,
    children: [
      for (final d in devices)
        DeviceView(
          look: look,
          device: d.device,
          channel: d.channel,
          mood: d.powered
              ? (mood == DeviceMood.celebrate
                    ? DeviceMood.celebrate
                    : DeviceMood.on)
              : DeviceMood.off,
          size: 46,
          badge: true,
          time: time,
        ),
    ],
  );
}

class _Stat extends StatelessWidget {
  const _Stat({required this.look, required this.label, required this.value});

  final LabLook look;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: look.labelStyle()),
      Text(
        value,
        style: look.chrome.levelNumeral.copyWith(color: look.palette.text),
      ),
    ],
  );
}

class _CoinReward extends StatelessWidget {
  const _CoinReward({required this.look, required this.amount});

  final LabLook look;
  final int amount;

  @override
  Widget build(BuildContext context) {
    final p = look.palette;
    return Row(
      children: [
        SizedBox.square(
          dimension: 48,
          child: CustomPaint(
            painter: _Burst(p.reward),
            child: Center(
              child: GlyphView(
                look: look,
                parts: Glyphs.icon(LabIcon.coin),
                size: 30,
                tint: p.reward,
              ),
            ),
          ),
        ),
        const SizedBox(width: Space.xs),
        Text('+$amount', style: look.glowing(look.chrome.title, p.text)),
      ],
    );
  }
}

/// Short reward rays behind the coin.
class _Burst extends CustomPainter {
  _Burst(this.colour);

  final Color colour;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    final paint = Paint()
      ..color = colour.withValues(alpha: 0.55)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 12; i++) {
      final a = i * math.pi / 6;
      final d = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(
        c + d * r * 0.72,
        c + d * r * (i.isEven ? 1.0 : 0.88),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_Burst old) => old.colour != colour;
}

class _Button extends StatelessWidget {
  const _Button({
    required this.look,
    required this.text,
    this.primary = true,
    this.colour,
    this.onTap,
  });

  final LabLook look;
  final String text;
  final bool primary;
  final Color? colour;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = look.palette;
    final fg = primary
        ? (colour == null ? p.onAccent : p.conductorHot)
        : p.text;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 52,
        alignment: Alignment.center,
        decoration: primary ? look.primary(colour: colour) : look.secondary(),
        child: Text(
          look.concept == ConceptId.modern ? text : text.toUpperCase(),
          style: look.chrome.button.copyWith(color: fg),
        ),
      ),
    );
  }
}
