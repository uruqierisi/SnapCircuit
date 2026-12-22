import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snap_circuit/app/shell/progress_provider.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/features/gameplay/player_controller.dart';
import 'package:snap_circuit/features/journey/journey_providers.dart';
import 'package:snap_circuit/features/journey/sig_journey_screen.dart';
import 'package:snap_circuit/features/menu/sig_home_hub.dart';
import 'package:snap_circuit/features/settings/feedback_provider.dart';
import 'package:snap_circuit/game/board/sig_device_art.dart';
import 'package:snap_circuit/game/progression/player_journey.dart';
import 'package:snap_circuit/services/audio/sig_feedback.dart';
import 'package:snap_circuit/shared/signature/sig_next_device_line.dart';
import 'package:snap_circuit/shared/signature/sig_pressable.dart';
import 'package:snap_circuit/shared/signature/sig_widgets.dart';

/// The Journey Rewards card on Home (Phase 17, D-072): progress to the
/// next reward node, the next device to collect, and how many rewards
/// wait to be claimed. Tapping opens the Journey Rewards track.
class SigJourneyEntry extends ConsumerWidget {
  const SigJourneyEntry({required this.palette, super.key});

  final SignaturePalette palette;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = palette;
    final progress = ref.watch(progressViewProvider);
    final player = ref.watch(playerControllerProvider).value?.player;
    final track = ref.watch(journeyRewardsProvider);
    if (progress == null || player == null) return const SizedBox.shrink();
    final done = progress.completedLevels;
    final node = track
        .nodeFrom(done + 1)
        .clamp(track.interval, progress.levels);
    final into = done - (node - track.interval);
    final waiting = player.claimableJourney(track).length;
    final next = progress.nextDevice;
    final label = waiting > 0
        ? '$waiting REWARD${waiting == 1 ? '' : 'S'} READY'
        : 'NEXT REWARD · LEVEL $node';
    return Semantics(
      button: true,
      label:
          'Journey rewards. ${waiting > 0 ? '$waiting reward${waiting == 1 ? '' : 's'} ready' : 'Next reward at level $node'}.'
          '${next == null ? '' : ' Next device ${next.$1.label} at level ${next.$2}.'}',
      excludeSemantics: true,
      child: SigPressable(
        onTap: () {
          ref.read(feedbackProvider).play(SigSound.ui);
          unawaited(
            Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const SigJourneyScreen()),
            ),
          );
        },
        child: SigHomeHub.isCramped(context)
            ? _compact(p, label, waiting)
            : SigGlass(
                palette: p,
                child: Row(
                  children: [
                    SigDeviceView(
                      palette: p,
                      size: 40,
                      state: SigDeviceState(
                        device: next?.$1 ?? DeviceModel.circuitCore,
                        channel: 0,
                        lit: next == null ? 1 : 0,
                        badge: false,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'JOURNEY · $label',
                            style: SigType.label.copyWith(
                              color: waiting > 0 ? p.accent : p.text,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(SigRadii.chip),
                            child: LinearProgressIndicator(
                              value: (into / track.interval).clamp(0, 1),
                              minHeight: 6,
                              color: p.energyOf(0),
                              backgroundColor: p.tray,
                            ),
                          ),
                          const SizedBox(height: 3),
                          if (next == null)
                            Text(
                              'EVERY DEVICE COLLECTED',
                              style: SigType.label.copyWith(
                                color: p.textMuted,
                                fontSize: 10,
                              ),
                            )
                          else
                            SigNextDeviceLine(
                              name: next.$1.label,
                              level: next.$2,
                              style: SigType.label.copyWith(
                                color: p.textMuted,
                                fontSize: 10,
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (waiting > 0)
                      Container(
                        margin: const EdgeInsets.only(left: 8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: p.success,
                          borderRadius: BorderRadius.circular(SigRadii.chip),
                        ),
                        child: Text(
                          '$waiting',
                          style: SigType.label.copyWith(color: p.onAccent),
                        ),
                      ),
                  ],
                ),
              ),
      ),
    );
  }

  /// One line on a cramped phone (Phase 18F.1 §17): the label and the
  /// ready count stay, the device, bar and next-device line go.
  Widget _compact(SignaturePalette p, String label, int waiting) => SigGlass(
    palette: p,
    child: Row(
      children: [
        Expanded(
          child: Text(
            'JOURNEY · $label',
            style: SigType.label.copyWith(
              color: waiting > 0 ? p.accent : p.text,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (waiting > 0)
          Text('$waiting', style: SigType.label.copyWith(color: p.success)),
      ],
    ),
  );
}
