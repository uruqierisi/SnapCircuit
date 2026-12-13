import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/game/board/sig_device_art.dart';
import 'package:snap_circuit/game/progression/emblems.dart';
import 'package:snap_circuit/game/progression/player_profile.dart';
import 'package:snap_circuit/game/progression/progress_view.dart';
import 'package:snap_circuit/shared/signature/sig_layers.dart';
import 'package:snap_circuit/shared/signature/sig_pressable.dart';
import 'package:snap_circuit/shared/signature/sig_widgets.dart';

/// The Player Profile (Phase 8, D-059): a badge chosen from collected
/// devices, a rank from total stars, and lifetime numbers. It keeps no
/// name or other personal data.
class SigProfile extends StatelessWidget {
  const SigProfile({
    required this.palette,
    required this.progress,
    required this.profile,
    required this.onBadge,
    this.onBack,
    super.key,
  });

  final SignaturePalette palette;
  final ProgressView progress;
  final PlayerProfile profile;
  final ValueChanged<DeviceModel?> onBadge;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final stars = progress.totalStars;
    final rank = PlayerRank.forStars(stars);
    final next = rank.next;
    final s = profile.stats;
    final badges = [
      null,
      ...DeviceModel.collectable.where(progress.isRevealed),
    ];
    return Stack(
      children: [
        Positioned.fill(child: SigBackdrop(palette: p)),
        SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
            children: [
              Row(
                children: [
                  if (onBack case final back?) ...[
                    SigBackButton(palette: p, onTap: back),
                    const SizedBox(width: 10),
                  ],
                  Text(
                    'PROFILE',
                    style: SigType.headline.copyWith(color: p.text),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _RankCard(
                palette: p,
                badge: profile.badge,
                rank: rank,
                stars: stars,
                next: next,
              ),
              const SizedBox(height: 16),
              SigHeading(palette: p, text: 'CAMPAIGN'),
              const SizedBox(height: 8),
              _Grid(
                palette: p,
                cells: [
                  ('LEVELS', '${progress.completedLevels}/${progress.levels}'),
                  ('STARS', '$stars/${progress.levels * 3}'),
                  ('3-STAR LEVELS', '${progress.perfectLevels}'),
                  (
                    'DEVICES',
                    '${progress.revealedDevices}/'
                        '${DeviceModel.collectable.length}',
                  ),
                  if (Emblems.all(progress.levels).isNotEmpty)
                    (
                      'EMBLEMS',
                      '${Emblems.earned(progress).length}/'
                          '${Emblems.all(progress.levels).length}',
                    ),
                ],
              ),
              const SizedBox(height: 16),
              SigHeading(palette: p, text: 'LIFETIME'),
              const SizedBox(height: 8),
              _Grid(
                palette: p,
                cells: [
                  ('WINS', '${s.wins}'),
                  ('LIVES LOST', '${s.failures}'),
                  ('BOOSTERS USED', '${s.boostersUsed}'),
                  ('STORE PURCHASES', '${s.purchases}'),
                  ('COINS EARNED', '${s.coinsEarned}'),
                  ('COINS SPENT', '${s.coinsSpent}'),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Lifetime numbers count from this version on.',
                style: SigType.label.copyWith(color: p.textMuted),
              ),
              const SizedBox(height: 16),
              SigHeading(palette: p, text: 'BADGE'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final d in badges)
                    _BadgeChoice(
                      palette: p,
                      device: d,
                      selected: d == profile.badge,
                      onTap: () => onBadge(d),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Collect devices on the map to earn more badges.',
                style: SigType.label.copyWith(color: p.textMuted),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _RankCard extends StatelessWidget {
  const _RankCard({
    required this.palette,
    required this.badge,
    required this.rank,
    required this.stars,
    required this.next,
  });

  final SignaturePalette palette;
  final DeviceModel? badge;
  final PlayerRank rank;
  final int stars;
  final PlayerRank? next;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final n = next;
    final share = n == null
        ? 1.0
        : ((stars - rank.stars) / (n.stars - rank.stars)).clamp(0.0, 1.0);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(SigRadii.panel),
        border: Border.all(color: p.surfaceEdge, width: 1.5),
      ),
      child: Row(
        children: [
          Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              color: p.tray,
              borderRadius: BorderRadius.circular(SigRadii.panel),
            ),
            alignment: Alignment.center,
            child: SigDeviceView(
              palette: p,
              size: 64,
              state: SigDeviceState(
                device: badge ?? DeviceModel.source,
                channel: 0,
                lit: 1,
                badge: false,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Semantics(
              container: true,
              label: n == null
                  ? 'Rank ${rank.title}, highest rank'
                  : 'Rank ${rank.title}, ${_stars(n.stars - stars)} to '
                        '${n.title}',
              excludeSemantics: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    rank.title.toUpperCase(),
                    style: SigType.counter.copyWith(color: p.text),
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(SigRadii.chip),
                    child: LinearProgressIndicator(
                      value: share,
                      minHeight: 8,
                      color: p.accent,
                      backgroundColor: p.surfaceHigh,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    n == null
                        ? 'HIGHEST RANK'
                        : '${_stars(n.stars - stars)} TO ${n.title}'
                              .toUpperCase(),
                    style: SigType.label.copyWith(color: p.textMuted),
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

String _stars(int n) => n == 1 ? '1 star' : '$n stars';

class _Grid extends StatelessWidget {
  const _Grid({required this.palette, required this.cells});

  final SignaturePalette palette;
  final List<(String, String)> cells;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return LayoutBuilder(
      builder: (context, box) {
        final width = (box.maxWidth - 8) / 2;
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (label, value) in cells)
              Semantics(
                container: true,
                label: '$label $value',
                excludeSemantics: true,
                child: Container(
                  width: width,
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                  decoration: BoxDecoration(
                    color: p.surface,
                    borderRadius: BorderRadius.circular(SigRadii.chip),
                    border: Border.all(color: p.surfaceEdge),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: SigType.label.copyWith(color: p.textMuted),
                      ),
                      Text(
                        value,
                        style: SigType.counter.copyWith(color: p.text),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _BadgeChoice extends StatelessWidget {
  const _BadgeChoice({
    required this.palette,
    required this.device,
    required this.selected,
    required this.onTap,
  });

  final SignaturePalette palette;
  final DeviceModel? device;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final d = device ?? DeviceModel.source;
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: 'Badge ${d.label}',
      onTap: onTap,
      excludeSemantics: true,
      child: SigPressable(
        onTap: onTap,
        child: Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            color: selected ? p.tray : p.surface,
            borderRadius: BorderRadius.circular(SigRadii.chip),
            border: Border.all(
              color: selected ? p.accent : p.surfaceEdge,
              width: selected ? 2.5 : 1,
            ),
          ),
          alignment: Alignment.center,
          child: SigDeviceView(
            palette: p,
            size: 42,
            state: SigDeviceState(
              device: d,
              channel: 0,
              lit: selected ? 1 : 0.4,
              badge: false,
            ),
          ),
        ),
      ),
    );
  }
}
