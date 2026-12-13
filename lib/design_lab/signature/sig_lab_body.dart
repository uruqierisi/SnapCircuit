import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/design_lab/board/lab_scene.dart';
import 'package:snap_circuit/design_lab/signature/sig_feedback.dart';
import 'package:snap_circuit/design_lab/signature/sig_scenes.dart';
import 'package:snap_circuit/design_lab/signature/sig_screen.dart';
import 'package:snap_circuit/design_lab/signature/sig_showcase.dart';
import 'package:snap_circuit/design_lab/signature/sig_sound_board.dart';
import 'package:snap_circuit/game/levels/campaign.dart';
import 'package:snap_circuit/game/levels/level_definition.dart';

/// What the Concept D part of the lab shows.
enum SigLabView { play, preview, sounds }

/// Lab-only Concept D settings (never persisted, never the production
/// settings).
final class SigLabState {
  SigLabView view = SigLabView.play;
  String preview = '15_victory';
  bool reducedMotion = false;
  final SigFeedbackLive feedback = SigFeedbackLive();
}

/// Concept D in the design lab: the playable level, any catalogue preview
/// (the same states the evidence captured), or the sound board.
class SigLabBody extends StatelessWidget {
  const SigLabBody({
    required this.state,
    required this.campaign,
    required this.level,
    required this.dark,
    this.onNext,
    super.key,
  });

  final SigLabState state;
  final Campaign campaign;
  final LevelDefinition level;
  final bool dark;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final p = dark ? SignaturePalette.darkMode : SignaturePalette.light;
    return switch (state.view) {
      SigLabView.sounds => SigSoundBoard(palette: p, feedback: state.feedback),
      SigLabView.preview => _preview(p),
      SigLabView.play => SigScreen(
        palette: p,
        scene: LabScene.start(level),
        tools: SigShowcase.tray(level.number),
        interactive: true,
        reducedMotion: state.reducedMotion,
        feedback: state.feedback,
        onNext: onNext,
      ),
    };
  }

  Widget _preview(SignaturePalette p) {
    final shots = SigShowcase(SigScenes(campaign)).shots();
    final shot = shots.firstWhere(
      (s) => s.name == state.preview,
      orElse: () => shots.first,
    );
    return shot.build(p);
  }
}

/// Concept D section of the lab drawer.
class SigLabControls extends StatefulWidget {
  const SigLabControls({
    required this.state,
    required this.campaign,
    required this.onChanged,
    super.key,
  });

  final SigLabState state;
  final Campaign campaign;
  final VoidCallback onChanged;

  @override
  State<SigLabControls> createState() => _SigLabControlsState();
}

class _SigLabControlsState extends State<SigLabControls> {
  late final List<SigShot> _shots = SigShowcase(SigScenes(widget.campaign))
      .shots();

  void _set(void Function(SigLabState s) change) {
    setState(() => change(widget.state));
    widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          children: [
            for (final (v, label) in const [
              (SigLabView.play, 'Play level'),
              (SigLabView.preview, 'Previews'),
              (SigLabView.sounds, 'Sound & haptics'),
            ])
              ChoiceChip(
                label: Text(label),
                selected: s.view == v,
                onSelected: (_) => _set((x) => x.view = v),
              ),
          ],
        ),
        SwitchListTile(
          title: const Text('Reduce motion'),
          value: s.reducedMotion,
          onChanged: (v) => _set((x) => x.reducedMotion = v),
        ),
        SwitchListTile(
          title: const Text('Sound'),
          value: s.feedback.sound,
          onChanged: (v) => _set((x) => x.feedback.sound = v),
        ),
        SwitchListTile(
          title: const Text('Haptics'),
          value: s.feedback.haptics,
          onChanged: (v) => _set((x) => x.feedback.haptics = v),
        ),
        if (s.view == SigLabView.preview)
          for (final shot in _shots)
            ListTile(
              dense: true,
              selected: shot.name == s.preview,
              title: Text(shot.title),
              subtitle: Text(shot.name),
              onTap: () => _set((x) => x.preview = shot.name),
            ),
      ],
    );
  }
}
