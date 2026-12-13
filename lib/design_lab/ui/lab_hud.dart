import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/tokens/dimensions.dart';
import 'package:snap_circuit/design_lab/art/concept_art.dart';
import 'package:snap_circuit/design_lab/art/glyphs.dart';
import 'package:snap_circuit/design_lab/concept.dart';
import 'package:snap_circuit/design_lab/ui/lab_kit.dart';

/// One objective device in the HUD.
typedef HudDevice = ({LabDevice device, int channel, bool powered});

/// What the lab HUD shows.
final class LabHudData {
  const LabHudData({
    required this.level,
    required this.lives,
    required this.coins,
    required this.devices,
    required this.movesLeft,
    required this.moveBudget,
    this.lifeJustLost = false,
  });

  final int level;
  final int lives;
  final int coins;
  final List<HudDevice> devices;
  final int movesLeft;
  final int moveBudget;

  /// Shows the cracked-heart state of the life that was just deducted.
  final bool lifeJustLost;

  int get powered => devices.where((d) => d.powered).length;
}

/// Compact two-row HUD: settings, lives, level and coins; then the
/// objective strip and the moves readout.
class LabHud extends StatelessWidget {
  const LabHud({required this.look, required this.data, super.key});

  static const int maxLives = 5;
  static const double rowHeight = 48;

  final LabLook look;
  final LabHudData data;

  @override
  Widget build(BuildContext context) {
    final p = look.palette;
    final c = look.chrome;
    return Padding(
      padding: const EdgeInsets.fromLTRB(Space.lg, Space.sm, Space.lg, 0),
      child: Column(
        children: [
          SizedBox(
            height: rowHeight,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Row(
                  children: [
                    _square(
                      GlyphView(
                        look: look,
                        parts: Glyphs.icon(LabIcon.gear),
                        size: 22,
                        tint: p.text,
                      ),
                    ),
                    const SizedBox(width: Space.sm),
                    _Hearts(
                      look: look,
                      lives: data.lives,
                      cracked: data.lifeJustLost,
                    ),
                    const Spacer(),
                    _coins(),
                  ],
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('LEVEL', style: look.labelStyle()),
                    Text(
                      '${data.level}',
                      style: look.glowing(c.levelNumeral, p.text),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: Space.sm),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _objective()),
                const SizedBox(width: Space.sm),
                _moves(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _square(Widget child) => Container(
    width: 44,
    height: 44,
    decoration: look.panel(),
    alignment: Alignment.center,
    child: child,
  );

  Widget _coins() {
    final p = look.palette;
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: Space.md),
      decoration: look.panel(),
      child: Row(
        children: [
          GlyphView(
            look: look,
            parts: Glyphs.icon(LabIcon.coin),
            size: 22,
            tint: p.reward,
          ),
          const SizedBox(width: Space.sm),
          Text(
            '${data.coins}',
            style: look.chrome.button.copyWith(
              color: p.text,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }

  Widget _objective() {
    final p = look.palette;
    final done = data.powered == data.devices.length;
    return Container(
      padding: const EdgeInsets.fromLTRB(
        Space.md,
        Space.sm,
        Space.md,
        Space.sm,
      ),
      decoration: look.panel(),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('POWER DEVICES', style: look.labelStyle()),
                const SizedBox(height: Space.xs),
                Wrap(
                  spacing: Space.xs,
                  children: [
                    for (final d in data.devices)
                      DeviceView(
                        look: look,
                        device: d.device,
                        channel: d.channel,
                        mood: d.powered ? DeviceMood.on : DeviceMood.off,
                        size: 34,
                      ),
                  ],
                ),
              ],
            ),
          ),
          Text(
            '${data.powered}/${data.devices.length}',
            style: look.glowing(look.chrome.button, done ? p.success : p.text),
          ),
        ],
      ),
    );
  }

  Widget _moves() {
    final p = look.palette;
    final low = data.movesLeft <= 2;
    final digits = low && look.concept != ConceptId.modern
        ? p.danger
        : p.readoutText;
    final fill = data.moveBudget == 0 ? 0.0 : data.movesLeft / data.moveBudget;
    return Container(
      width: 104,
      padding: const EdgeInsets.fromLTRB(
        Space.md,
        Space.sm,
        Space.md,
        Space.sm,
      ),
      decoration: look.readout(),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            'MOVES LEFT',
            style: look.labelStyle(digits.withValues(alpha: 0.75)),
          ),
          const SizedBox(height: Space.xxs),
          Text(
            '${data.movesLeft}',
            style: look.glowing(look.chrome.numeral, digits),
          ),
          const SizedBox(height: Space.xs),
          ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: SizedBox(
              height: 3,
              child: LinearProgressIndicator(
                value: fill.clamp(0, 1),
                color: digits,
                backgroundColor: digits.withValues(alpha: 0.18),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Hearts extends StatelessWidget {
  const _Hearts({
    required this.look,
    required this.lives,
    required this.cracked,
  });

  final LabLook look;
  final int lives;
  final bool cracked;

  @override
  Widget build(BuildContext context) {
    final p = look.palette;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < LabHud.maxLives; i++)
          Padding(
            padding: const EdgeInsets.only(right: Space.xxs),
            child: i == lives && cracked
                ? _CrackedHeart(look: look)
                : GlyphView(
                    look: look,
                    parts: Glyphs.icon(LabIcon.heart),
                    size: 17,
                    tint: i < lives
                        ? p.danger
                        : p.textMuted.withValues(alpha: 0.35),
                    emphasis: i < lives,
                  ),
          ),
      ],
    );
  }
}

/// The heart that was just lost: split in two halves drifting apart.
class _CrackedHeart extends StatelessWidget {
  const _CrackedHeart({required this.look});

  final LabLook look;

  @override
  Widget build(BuildContext context) {
    final p = look.palette;
    Widget half(Alignment a, double dx, double turn) => ClipRect(
      child: Align(
        alignment: a,
        widthFactor: 0.5,
        child: Transform.translate(
          offset: Offset(dx, 1),
          child: Transform.rotate(
            angle: turn,
            child: GlyphView(
              look: look,
              parts: Glyphs.icon(LabIcon.heart),
              size: 17,
              tint: p.danger,
            ),
          ),
        ),
      ),
    );
    return Opacity(
      opacity: 0.85,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          half(Alignment.centerLeft, -1.5, -0.18),
          half(Alignment.centerRight, 1.5, 0.18),
        ],
      ),
    );
  }
}
