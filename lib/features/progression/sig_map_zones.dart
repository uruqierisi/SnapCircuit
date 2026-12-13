import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/features/progression/sig_world_picker.dart';
import 'package:snap_circuit/game/levels/campaign_structure.dart';
import 'package:snap_circuit/game/progression/progress_view.dart';
import 'package:snap_circuit/shared/signature/sig_pressable.dart';

/// The map's place in the 10,000-level campaign (Phase 16, D-070): the
/// world and 100-level sector on screen, arrows to the neighbouring
/// sectors and the WORLDS picker. Only open sectors can be shown, so the
/// map never reveals or bypasses locked progress.
class SigZoneBar extends StatelessWidget {
  const SigZoneBar({
    required this.palette,
    required this.progress,
    required this.zone,
    required this.onZone,
    super.key,
  });

  final SignaturePalette palette;
  final ProgressView progress;

  /// The 100-level sector shown (0-based).
  final int zone;
  final ValueChanged<int> onZone;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final world = zone ~/ CampaignStructure.sectorsPerWorld;
    final first = CampaignStructure.firstOfSector(zone);
    final percent = (progress.zoneCompletion(zone) * 100).floor();
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
      child: Row(
        children: [
          _Arrow(
            palette: p,
            left: true,
            label: 'Previous sector',
            onTap: zone > 0 ? () => onZone(zone - 1) : null,
          ),
          Expanded(
            child: Semantics(
              container: true,
              label:
                  'World ${world + 1}, ${CampaignStructure.worldName(world)}, '
                  'sector ${zone % CampaignStructure.sectorsPerWorld + 1}, '
                  '$percent percent complete',
              excludeSemantics: true,
              child: Column(
                children: [
                  Text(
                    'WORLD ${world + 1} · '
                    '${CampaignStructure.worldName(world).toUpperCase()}',
                    style: SigType.label.copyWith(color: p.text),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    'SECTOR ${zone % CampaignStructure.sectorsPerWorld + 1} · '
                    'LEVELS $first–${first + 99} · $percent%',
                    style: SigType.label.copyWith(color: p.textMuted),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),
          _Arrow(
            palette: p,
            left: false,
            label: 'Next sector',
            onTap: progress.isZoneOpen(zone + 1)
                ? () => onZone(zone + 1)
                : null,
          ),
          const SizedBox(width: 6),
          _WorldsButton(
            palette: p,
            onTap: () => showWorldPicker(
              context,
              palette: p,
              progress: progress,
              zone: zone,
              onZone: onZone,
            ),
          ),
        ],
      ),
    );
  }
}

class _Arrow extends StatelessWidget {
  const _Arrow({
    required this.palette,
    required this.left,
    required this.label,
    required this.onTap,
  });

  final SignaturePalette palette;
  final bool left;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final tap = onTap;
    return Semantics(
      container: true,
      button: true,
      enabled: tap != null,
      label: label,
      onTap: tap,
      excludeSemantics: true,
      child: SigPressable(
        onTap: tap ?? () {},
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(color: p.surface, shape: BoxShape.circle),
          child: Icon(
            left ? Icons.chevron_left : Icons.chevron_right,
            color: tap == null ? p.surfaceEdge : p.text,
          ),
        ),
      ),
    );
  }
}

class _WorldsButton extends StatelessWidget {
  const _WorldsButton({required this.palette, required this.onTap});

  final SignaturePalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Semantics(
      container: true,
      button: true,
      label: 'Choose world and sector',
      onTap: onTap,
      excludeSemantics: true,
      child: SigPressable(
        onTap: onTap,
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: p.accent,
            borderRadius: BorderRadius.circular(SigRadii.button),
          ),
          child: Text(
            'WORLDS',
            style: SigType.label.copyWith(color: p.onAccent),
          ),
        ),
      ),
    );
  }
}
