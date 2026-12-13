import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/tokens/dimensions.dart';
import 'package:snap_circuit/design_lab/art/concept_art.dart';
import 'package:snap_circuit/design_lab/art/glyphs.dart';
import 'package:snap_circuit/design_lab/concept.dart';
import 'package:snap_circuit/design_lab/ui/lab_backdrop.dart';
import 'package:snap_circuit/design_lab/ui/lab_kit.dart';

/// The concept's complete object system on one sheet: all eleven devices
/// unpowered and powered, every device state, the five boosters and the HUD
/// icons.
class LabDeviceSheet extends StatelessWidget {
  const LabDeviceSheet({required this.look, this.time = 0.4, super.key});

  final LabLook look;
  final double time;

  @override
  Widget build(BuildContext context) {
    final p = look.palette;
    return LabBackdrop(
      look: look,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(Space.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${look.concept.tag} · DESIGN PREVIEW',
                style: look.labelStyle(p.accent),
              ),
              Text(
                'DEVICE SYSTEM',
                style: look.glowing(look.chrome.title, p.text),
              ),
              const SizedBox(height: Space.md),
              Expanded(
                child: GridView.count(
                  crossAxisCount: 2,
                  mainAxisSpacing: Space.sm,
                  crossAxisSpacing: Space.sm,
                  childAspectRatio: 2.35,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    for (final (i, d) in LabDevice.values.indexed)
                      _device(d, i),
                    _states(),
                  ],
                ),
              ),
              const SizedBox(height: Space.sm),
              _row('BOOSTERS', [
                for (final b in LabBooster.values)
                  GlyphView(
                    look: look,
                    parts: Glyphs.booster(b),
                    size: 34,
                    tint: p.channel(b.index),
                  ),
              ]),
              const SizedBox(height: Space.sm),
              _row('HUD', [
                GlyphView(
                  look: look,
                  parts: Glyphs.icon(LabIcon.heart),
                  size: 28,
                  tint: p.danger,
                ),
                GlyphView(
                  look: look,
                  parts: Glyphs.icon(LabIcon.coin),
                  size: 28,
                  tint: p.reward,
                ),
                GlyphView(
                  look: look,
                  parts: Glyphs.icon(LabIcon.star),
                  size: 28,
                  tint: p.reward,
                ),
                GlyphView(
                  look: look,
                  parts: Glyphs.icon(LabIcon.gear),
                  size: 28,
                  tint: p.text,
                ),
                GlyphView(
                  look: look,
                  parts: Glyphs.icon(LabIcon.pause),
                  size: 28,
                  tint: p.text,
                ),
                GlyphView(
                  look: look,
                  parts: Glyphs.icon(LabIcon.lock),
                  size: 28,
                  tint: p.lockedMark,
                ),
              ]),
            ],
          ),
        ),
      ),
    );
  }

  Widget _device(LabDevice d, int i) {
    final channel = i % 4;
    return Container(
      decoration: look.panel(),
      padding: const EdgeInsets.symmetric(horizontal: Space.sm),
      child: Row(
        children: [
          DeviceView(
            look: look,
            device: d,
            mood: DeviceMood.off,
            size: 52,
            channel: channel,
          ),
          DeviceView(
            look: look,
            device: d,
            mood: DeviceMood.on,
            size: 52,
            channel: channel,
            time: time,
            badge: true,
          ),
          const SizedBox(width: Space.xs),
          Expanded(
            child: Text(
              d.label.toUpperCase(),
              maxLines: 2,
              style: look.labelStyle(look.palette.text),
            ),
          ),
        ],
      ),
    );
  }

  /// One device through every state: off, on, wrong channel, celebrate.
  Widget _states() => Container(
    decoration: look.panel(),
    padding: const EdgeInsets.symmetric(horizontal: Space.xs),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        for (final m in DeviceMood.values)
          DeviceView(
            look: look,
            device: LabDevice.lamp,
            mood: m,
            size: 40,
            channel: 1,
            time: time,
          ),
      ],
    ),
  );

  Widget _row(String label, List<Widget> items) => Container(
    decoration: look.panel(),
    padding: const EdgeInsets.symmetric(
      horizontal: Space.md,
      vertical: Space.sm,
    ),
    child: Row(
      children: [
        SizedBox(width: 78, child: Text(label, style: look.labelStyle())),
        for (final w in items) Expanded(child: Center(child: w)),
      ],
    ),
  );
}
