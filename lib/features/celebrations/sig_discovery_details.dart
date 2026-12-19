import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/app/theme/tokens/dimensions.dart';
import 'package:snap_circuit/features/celebrations/celebration_timeline.dart';
import 'package:snap_circuit/features/progression/sig_device_detail.dart';
import 'package:snap_circuit/game/milestones/milestone.dart';
import 'package:snap_circuit/shared/signature/sig_button.dart';

/// The Discovery Lab's foot (Phase 18C Part 2): the device's name, what
/// it does, the real collection progress, CONTINUE and VIEW COLLECTION.
/// Its height is known ahead ([fixedHeight] plus scaled [textHeight]), so
/// the lab reserves the region and the art never runs under it.
class SigDiscoveryDetails extends StatelessWidget {
  const SigDiscoveryDetails({
    required this.milestone,
    required this.t,
    required this.onContinue,
    this.onViewCollection,
    super.key,
  });

  final DeviceMilestone milestone;
  final double t;
  final VoidCallback onContinue;
  final VoidCallback? onViewCollection;

  /// Gaps, bar and button bodies (dp, not scaled with text).
  static const double fixedHeight = 104;

  /// Name, two description lines, progress label and the text button at
  /// text scale 1.
  static const double textHeight = 160;

  @override
  Widget build(BuildContext context) {
    const p = SignaturePalette.darkMode;
    final m = milestone;
    final details = CelebrationTimeline.details(t);
    final buttons = CelebrationTimeline.buttons(t);
    final usable = t >= 1 || buttons >= 1;
    final bar = CelebrationTimeline.bar(t);
    final value = ((m.collected - 1) + bar) / m.total;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Opacity(
          opacity: details,
          child: Column(
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  m.device.label.toUpperCase(),
                  maxLines: 1,
                  style: SigType.headline.copyWith(
                    color: p.text,
                    fontSize: 30,
                    shadows: [Shadow(color: p.shadow, blurRadius: 10)],
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                SigDeviceDetail.describe(m.device),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: SigType.body.copyWith(color: p.text, fontSize: 15),
              ),
              const SizedBox(height: Space.sm),
              Text(
                'DEVICE COLLECTION · ${m.collected} / ${m.total}',
                style: SigType.label.copyWith(color: p.textMuted, fontSize: 12),
              ),
              const SizedBox(height: Space.xs),
              ClipRRect(
                borderRadius: BorderRadius.circular(SigRadii.chip),
                child: LinearProgressIndicator(
                  value: value.clamp(0.0, 1.0),
                  minHeight: 8,
                  color: p.success,
                  backgroundColor: p.surfaceEdge,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: Space.md),
        Opacity(
          opacity: buttons,
          child: IgnorePointer(
            ignoring: !usable,
            child: Column(
              children: [
                SigButton(
                  palette: p,
                  label: 'CONTINUE',
                  colour: p.success,
                  onPressed: onContinue,
                ),
                if (onViewCollection case final view?)
                  TextButton(
                    onPressed: view,
                    child: Text(
                      'VIEW COLLECTION',
                      style: SigType.label.copyWith(color: p.text),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
