import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/shared/signature/sig_boosters.dart';
import 'package:snap_circuit/shared/signature/sig_icons.dart';
import 'package:snap_circuit/shared/signature/sig_ink.dart';

/// The badge in a slot's corner: stock count, coin price, or lock level.
class SigToolCorner extends StatelessWidget {
  const SigToolCorner({required this.palette, required this.tool, super.key});

  final SignaturePalette palette;
  final SigTool tool;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final (
      Widget? lead,
      String text,
      Color fill,
      Color ink,
    ) = switch (tool.state) {
      SigToolState.unavailable => (
        SigArt(
          size: 10,
          look: (p, #lock),
          draw: (c) => SigIcons.lock(c, p, p.onAccent),
        ),
        'LV ${tool.unlockLevel}',
        p.lockedBody,
        p.onAccent,
      ),
      SigToolState.notYet => (
        SigArt(
          size: 10,
          look: (p, #lock),
          draw: (c) => SigIcons.lock(c, p, p.onAccent),
        ),
        'SOON',
        p.lockedBody,
        p.onAccent,
      ),
      SigToolState.empty => (
        SigArt(size: 12, look: (p, #coin), draw: (c) => SigIcons.coin(c, p)),
        '${tool.cost}',
        tool.affordable ? p.tray : p.danger,
        tool.affordable ? p.textOnTray : p.onAccent,
      ),
      _ when tool.free => (null, 'FREE ${tool.count}', p.success, p.onAccent),
      _ => (null, '${tool.count}', p.accent, p.onAccent),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      constraints: const BoxConstraints(minWidth: 22, minHeight: 20),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(SigRadii.chip),
        border: Border.all(color: p.surface, width: 2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (lead != null) ...[lead, const SizedBox(width: 3)],
          Text(text, style: SigType.counter.copyWith(color: ink, fontSize: 13)),
        ],
      ),
    );
  }
}
