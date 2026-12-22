import 'package:flutter/material.dart';
import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/game/board/board_scene.dart';
import 'package:snap_circuit/game/board/sig_board_game.dart';
import 'package:snap_circuit/game/feel/ohmi_mood.dart';
import 'package:snap_circuit/shared/signature/sig_mascot.dart';
import 'package:snap_circuit/shared/signature/sig_mascot_emote.dart';

/// Ohmi beside play (Phase 18F §13): in the free band under the board
/// assembly, only when Ohmi fits there whole, so it never covers a tile,
/// a device or a control. Reacts with [OhmiState]'s moods.
class SigGameplayOhmi extends StatelessWidget {
  const SigGameplayOhmi({
    required this.scene,
    required this.area,
    required this.state,
    required this.time,
    required this.still,
    super.key,
  });

  /// Smallest and largest Ohmi heights, and the clearance kept around it.
  static const double minHeight = 52;
  static const double maxHeight = 84;
  static const double clearance = 6;

  final BoardScene scene;
  final Size area;
  final OhmiState state;
  final ValueNotifier<double> time;
  final bool still;

  /// The board area's companion while [scene] is in play (null hides
  /// Ohmi: the result panels have their own Ohmi).
  static Widget Function(Size area)? builder({
    required BoardScene? scene,
    required OhmiState state,
    required ValueNotifier<double> time,
    required bool still,
  }) => switch (scene) {
    final s? => (area) => SigGameplayOhmi(
      scene: s,
      area: area,
      state: state,
      time: time,
      still: still,
    ),
    null => null,
  };

  /// Where Ohmi stands in the board area, or null when the band under the
  /// board is too small for a whole, readable Ohmi.
  static Rect? placeFor(BoardScene scene, Size area) {
    final layout = SigBoardGame.layoutFor(scene, area.width, area.height);
    final band = area.height - layout.assembly.bottom - 2 * clearance;
    if (band < minHeight) return null;
    final h = band.clamp(minHeight, maxHeight);
    final left = layout.assembly.left.clamp(clearance, area.width - h);
    return Rect.fromLTWH(
      left,
      layout.assembly.bottom + clearance + (band - h) / 2,
      h,
      h,
    );
  }

  /// The pose, eyes and gaze of each mood. The board is up and to the
  /// right of Ohmi; the moves counter straight up.
  static ({MascotPose? pose, MascotEmote emote, Offset? look}) lookOf(
    OhmiMood mood,
  ) => switch (mood) {
    OhmiMood.idle => (pose: null, emote: MascotEmote.happy, look: null),
    OhmiMood.thinking => (
      pose: MascotPose.idle,
      emote: MascotEmote.thinking,
      look: const Offset(0.7, -0.7),
    ),
    OhmiMood.pleased => (
      pose: MascotPose.point,
      emote: MascotEmote.happy,
      look: const Offset(0.7, -0.7),
    ),
    OhmiMood.delighted => (
      pose: MascotPose.cheer,
      emote: MascotEmote.starstruck,
      look: null,
    ),
    OhmiMood.worried => (
      pose: MascotPose.worried,
      emote: MascotEmote.focused,
      look: const Offset(-0.2, -1),
    ),
    OhmiMood.surprised => (
      pose: MascotPose.cheer,
      emote: MascotEmote.surprised,
      look: null,
    ),
    OhmiMood.energized => (pose: null, emote: MascotEmote.proud, look: null),
  };

  @override
  Widget build(BuildContext context) {
    final place = placeFor(scene, area);
    if (place == null) return const SizedBox.shrink();
    // The clock ticks every frame, the look rarely: the same widget is
    // returned until the look changes, so Flutter skips the rebuild.
    Object? shown;
    Widget? mascot;
    return Stack(
      children: [
        Positioned.fromRect(
          rect: place,
          child: IgnorePointer(
            child: ExcludeSemantics(
              child: ValueListenableBuilder<double>(
                valueListenable: time,
                builder: (context, t, _) {
                  final look = lookOf(state.at(t).mood);
                  final kept = mascot;
                  if (look == shown && kept != null) return kept;
                  shown = look;
                  return mascot = SigMascot(
                    height: place.height,
                    still: still,
                    pose: look.pose,
                    emote: look.emote,
                    look: look.look,
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }
}
