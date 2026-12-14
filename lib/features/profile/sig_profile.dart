import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/app/theme/cosmetic_looks.dart';
import 'package:snap_circuit/features/profile/sig_achievements.dart';
import 'package:snap_circuit/features/profile/sig_profile_hero.dart';
import 'package:snap_circuit/features/profile/sig_profile_parts.dart';
import 'package:snap_circuit/game/board/sig_device_art.dart';
import 'package:snap_circuit/game/progression/achievements.dart';
import 'package:snap_circuit/game/progression/emblems.dart';
import 'package:snap_circuit/game/progression/player_profile.dart';
import 'package:snap_circuit/game/progression/progress_view.dart';
import 'package:snap_circuit/shared/signature/sig_layers.dart';
import 'package:snap_circuit/shared/signature/sig_pressable.dart';
import 'package:snap_circuit/shared/signature/sig_widgets.dart';

/// The Player Profile (Phase 8, D-059; redesigned in Phase 17.7): a
/// player card with the badge in its frame and the rank, achievement
/// medals, world emblems, the record book and the badge choice. It keeps
/// no name or other personal data, and every number is the real save.
class SigProfile extends StatelessWidget {
  const SigProfile({
    required this.palette,
    required this.progress,
    required this.profile,
    required this.onBadge,
    this.onBack,
    this.frame,
    this.achievements = const [],
    this.onLooks,
    super.key,
  });

  final SignaturePalette palette;
  final ProgressView progress;
  final PlayerProfile profile;
  final ValueChanged<DeviceModel?> onBadge;
  final VoidCallback? onBack;

  /// The equipped profile frame (Phase 17.9).
  final FrameLook? frame;
  final List<AchievementStatus> achievements;

  /// Opens the frame looks.
  final VoidCallback? onLooks;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final stars = progress.totalStars;
    final rank = PlayerRank.forStars(stars);
    final s = profile.stats;
    final badges = [
      null,
      ...DeviceModel.collectable.where(progress.isRevealed),
    ];
    final emblems = Emblems.all(progress.levels);
    final earned = Emblems.earned(progress).map((e) => e.id).toSet();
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
              SigProfileHero(
                palette: p,
                badge: profile.badge,
                rank: rank,
                stars: stars,
                next: rank.next,
                frame: frame,
                onFrame: onLooks,
                chips: [
                  ('LEVELS', '${progress.completedLevels}/${progress.levels}'),
                  ('STARS', '$stars/${progress.levels * 3}'),
                  (
                    'DEVICES',
                    '${progress.revealedDevices}/'
                        '${DeviceModel.collectable.length}',
                  ),
                ],
              ),
              if (achievements.isNotEmpty) ...[
                const SizedBox(height: 18),
                SigHeading(
                  palette: p,
                  text:
                      'ACHIEVEMENTS · ${Achievements.medals(achievements)}/'
                      '${Achievements.maxMedals} MEDALS',
                ),
                const SizedBox(height: 10),
                SigAchievements(palette: p, statuses: achievements),
              ],
              if (emblems.isNotEmpty) ...[
                const SizedBox(height: 18),
                SigHeading(
                  palette: p,
                  text: 'EMBLEMS · ${earned.length}/${emblems.length}',
                ),
                const SizedBox(height: 8),
                SigEmblemStrip(palette: p, emblems: emblems, earned: earned),
              ],
              const SizedBox(height: 18),
              SigHeading(palette: p, text: 'RECORD BOOK'),
              const SizedBox(height: 8),
              SigRecordBook(
                palette: p,
                rows: [
                  ('3-STAR LEVELS', '${progress.perfectLevels}'),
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
              const SizedBox(height: 18),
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
