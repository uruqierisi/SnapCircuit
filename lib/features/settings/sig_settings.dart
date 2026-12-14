import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/core/constants/app_constants.dart';
import 'package:snap_circuit/features/settings/game_preferences.dart';
import 'package:snap_circuit/shared/signature/sig_icons.dart';
import 'package:snap_circuit/shared/signature/sig_ink.dart';
import 'package:snap_circuit/shared/signature/sig_layers.dart';
import 'package:snap_circuit/shared/signature/sig_pressable.dart';

/// What the settings screen shows and changes.
typedef SigSettingsData = ({GamePreferences prefs, ThemeMode theme});

/// Settings (GDD §16): sound, haptics, reduced motion, theme, and About
/// with the exact attribution and the developer website.
class SigSettings extends StatelessWidget {
  const SigSettings({
    required this.palette,
    required this.data,
    required this.onSound,
    required this.onHaptics,
    this.onMusic,
    required this.onReducedMotion,
    required this.onTheme,
    this.onLicences,
    this.onBack,
    super.key,
  });

  final SignaturePalette palette;
  final SigSettingsData data;
  final ValueChanged<bool> onSound;

  /// Null hides the Music row (no music in this build).
  final ValueChanged<bool>? onMusic;
  final ValueChanged<bool> onHaptics;
  final ValueChanged<bool> onReducedMotion;
  final ValueChanged<ThemeMode> onTheme;
  final VoidCallback? onLicences;
  final VoidCallback? onBack;

  static TextStyle rowStyle(SignaturePalette p) => SigType.body.copyWith(
    color: p.text,
    fontWeight: FontWeight.w700,
    fontSize: 16,
  );

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final prefs = data.prefs;
    return Stack(
      children: [
        Positioned.fill(child: SigBackdrop(palette: p)),
        SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              Row(
                children: [
                  if (onBack case final back?) ...[
                    SigBackButton(palette: p, onTap: back),
                    const SizedBox(width: 12),
                  ],
                  Text(
                    'SETTINGS',
                    style: SigType.headline.copyWith(color: p.text),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _Group(
                palette: p,
                children: [
                  if (onMusic case final music?)
                    _Toggle(
                      palette: p,
                      label: 'Music',
                      on: prefs.music,
                      onChanged: music,
                    ),
                  _Toggle(
                    palette: p,
                    label: 'Sound effects',
                    on: prefs.sound,
                    onChanged: onSound,
                  ),
                  _Toggle(
                    palette: p,
                    label: 'Haptics',
                    on: prefs.haptics,
                    onChanged: onHaptics,
                  ),
                  _Toggle(
                    palette: p,
                    label: 'Reduce motion',
                    on: prefs.reducedMotion,
                    onChanged: onReducedMotion,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _Group(
                palette: p,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: [
                        Text('Theme', style: rowStyle(p)),
                        const Spacer(),
                        _Segments(
                          palette: p,
                          selected: data.theme,
                          onSelect: onTheme,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _Group(
                palette: p,
                children: [_About(palette: p, onLicences: onLicences)],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _About extends StatelessWidget {
  const _About({required this.palette, this.onLicences});

  final SignaturePalette palette;
  final VoidCallback? onLicences;

  Future<void> _copyLink(BuildContext context) async {
    await Clipboard.setData(
      const ClipboardData(text: AppConstants.developerUrl),
    );
    if (!context.mounted) return;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      const SnackBar(content: Text('${AppConstants.developerUrl} copied')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('About', style: SigSettings.rowStyle(p)),
          const SizedBox(height: 6),
          Text(
            '${AppConstants.displayName}  ·  ${AppConstants.tagline}',
            style: SigType.label.copyWith(color: p.textMuted),
          ),
          const SizedBox(height: 8),
          Semantics(
            container: true,
            button: true,
            label:
                '${AppConstants.attribution}. '
                'Copies ${AppConstants.developerUrl}',
            onTap: () => _copyLink(context),
            excludeSemantics: true,
            child: SigPressable(
              onTap: () => _copyLink(context),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppConstants.attribution,
                      style: SigType.body.copyWith(
                        color: p.accent,
                        fontWeight: FontWeight.w700,
                        decoration: TextDecoration.underline,
                        decorationColor: p.accent,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      AppConstants.developerUrl,
                      style: SigType.body.copyWith(
                        color: p.textMuted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (onLicences case final licences?)
            Semantics(
              container: true,
              button: true,
              label: 'Licences',
              onTap: licences,
              excludeSemantics: true,
              child: SigPressable(
                onTap: licences,
                child: SizedBox(
                  height: 48,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Licences',
                      style: SigType.body.copyWith(
                        color: p.text,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({required this.palette, required this.children});

  final SignaturePalette palette;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
    decoration: BoxDecoration(
      color: palette.surface,
      borderRadius: BorderRadius.circular(SigRadii.panel),
      border: Border.all(color: palette.surfaceEdge),
    ),
    child: Column(children: children),
  );
}

class _Toggle extends StatelessWidget {
  const _Toggle({
    required this.palette,
    required this.label,
    required this.on,
    required this.onChanged,
  });

  final SignaturePalette palette;
  final String label;
  final bool on;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Semantics(
      toggled: on,
      button: true,
      label: label,
      onTap: () => onChanged(!on),
      excludeSemantics: true,
      child: SigPressable(
        onTap: () => onChanged(!on),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: [
              Text(label, style: SigSettings.rowStyle(p)),
              const Spacer(),
              AnimatedContainer(
                duration: SigMotion.press,
                width: 56,
                height: 32,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: on ? p.success : p.lockedBody,
                  borderRadius: BorderRadius.circular(16),
                ),
                alignment: on ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: p.core,
                    shape: BoxShape.circle,
                    boxShadow: [BoxShadow(color: p.shadow, blurRadius: 3)],
                  ),
                  child: on
                      ? SigArt(
                          size: 14,
                          draw: (c) => c.drawPath(
                            SigIcons.bolt(0.9),
                            Paint()..color = p.success,
                          ),
                        )
                      : null,
                ),
              ),
              const SizedBox(width: 4),
              SizedBox(
                width: 30,
                child: Text(
                  on ? 'ON' : 'OFF',
                  style: SigType.label.copyWith(color: p.textMuted),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Segments extends StatelessWidget {
  const _Segments({
    required this.palette,
    required this.selected,
    required this.onSelect,
  });

  final SignaturePalette palette;
  final ThemeMode selected;
  final ValueChanged<ThemeMode> onSelect;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: p.surfaceHigh,
        borderRadius: BorderRadius.circular(SigRadii.chip + 3),
        border: Border.all(color: p.surfaceEdge),
      ),
      child: Row(
        children: [
          for (final (mode, label) in const [
            (ThemeMode.light, 'LIGHT'),
            (ThemeMode.dark, 'DARK'),
            (ThemeMode.system, 'SYSTEM'),
          ])
            Semantics(
              container: true,
              button: true,
              selected: mode == selected,
              label: '$label theme',
              onTap: () => onSelect(mode),
              excludeSemantics: true,
              child: SigPressable(
                onTap: () => onSelect(mode),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 40),
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: mode == selected ? p.accent : null,
                    borderRadius: BorderRadius.circular(SigRadii.chip),
                  ),
                  child: Text(
                    label,
                    style: SigType.label.copyWith(
                      color: mode == selected ? p.onAccent : p.textMuted,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
