import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/game/progression/emblems.dart';
import 'package:snap_circuit/shared/signature/sig_icons.dart';
import 'package:snap_circuit/shared/signature/sig_ink.dart';

/// World and landmark emblems as engraved tokens: lit when earned.
class SigEmblemStrip extends StatelessWidget {
  const SigEmblemStrip({
    required this.palette,
    required this.emblems,
    required this.earned,
    super.key,
  });

  final SignaturePalette palette;
  final List<Emblem> emblems;
  final Set<String> earned;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return SizedBox(
      height: 66,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: emblems.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final e = emblems[i];
          final on = earned.contains(e.id);
          final [kind, value] = e.id.split(':');
          final mark = kind == 'world'
              ? '${int.parse(value) + 1}'
              : '${int.parse(value) ~/ 1000}K';
          return Semantics(
            label: '${e.title}, ${on ? 'earned' : 'not earned yet'}',
            excludeSemantics: true,
            child: Container(
              width: 52,
              decoration: BoxDecoration(
                color: on ? p.tray : p.surface,
                borderRadius: BorderRadius.circular(SigRadii.chip),
                border: Border.all(
                  color: on ? p.gold : p.surfaceEdge,
                  width: on ? 2 : 1,
                ),
                boxShadow: on
                    ? [
                        BoxShadow(
                          color: p.gold.withValues(alpha: 0.35),
                          blurRadius: 8,
                        ),
                      ]
                    : null,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SigArt(
                    size: 20,
                    draw: (c) => on
                        ? c.drawPath(
                            SigIcons.bolt(0.9),
                            Paint()..color = p.gold,
                          )
                        : SigIcons.lock(c, p, p.textMuted),
                  ),
                  Text(
                    kind == 'world' ? 'W$mark' : mark,
                    style: SigType.label.copyWith(
                      color: on ? p.textOnTray : p.textMuted,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Lifetime and campaign records as a ruled list (label left, value
/// right), each row one spoken label.
class SigRecordBook extends StatelessWidget {
  const SigRecordBook({required this.palette, required this.rows, super.key});

  final SignaturePalette palette;
  final List<(String, String)> rows;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(SigRadii.panel),
        border: Border.all(color: p.surfaceEdge, width: 1.5),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: Column(
        children: [
          for (final (i, (label, value)) in rows.indexed)
            Semantics(
              container: true,
              label: '$label $value',
              excludeSemantics: true,
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  border: i == rows.length - 1
                      ? null
                      : Border(bottom: BorderSide(color: p.surfaceEdge)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        label,
                        style: SigType.label.copyWith(color: p.textMuted),
                      ),
                    ),
                    Text(
                      value,
                      style: SigType.counter.copyWith(
                        color: p.text,
                        fontSize: 20,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
