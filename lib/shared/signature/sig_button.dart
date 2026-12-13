import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';

/// How prominent a [SigButton] is.
enum SigButtonKind {
  /// A raised, filled enamel slab: the one action the screen wants.
  primary,

  /// A flat outlined button on the surrounding surface: cancel, back,
  /// menu. Its label and outline use the palette's text colours, so it
  /// stays readable on light and dark surfaces alike.
  secondary,
}

/// The game button: a raised enamel slab with a bevel, pressed state and
/// big condensed label ([SigButtonKind.primary]), or a quiet outlined
/// button for the alternative action ([SigButtonKind.secondary]).
class SigButton extends StatefulWidget {
  const SigButton({
    required this.palette,
    required this.label,
    required this.onPressed,
    this.colour,
    this.height = 58,
    this.icon,
    this.kind = SigButtonKind.primary,
    super.key,
  });

  /// An outlined secondary button.
  const SigButton.secondary({
    required this.palette,
    required this.label,
    required this.onPressed,
    this.height = 50,
    this.icon,
    super.key,
  }) : colour = null,
       kind = SigButtonKind.secondary;

  /// WCAG AA for large text, which every button label is (22 px bold).
  static const double minLabelContrast = 3;

  final SignaturePalette palette;
  final String label;
  final VoidCallback? onPressed;
  final Color? colour;
  final double height;
  final Widget? icon;
  final SigButtonKind kind;

  /// The label colour for a primary button filled with [fill]: the
  /// palette's light label while it reads at [minLabelContrast], otherwise
  /// the darkest ink, so no fill can hide its label.
  static Color labelOn(Color fill, SignaturePalette p) =>
      contrast(p.onAccent, fill) >= minLabelContrast ? p.onAccent : p.groove;

  /// WCAG contrast ratio between two opaque colours.
  static double contrast(Color a, Color b) {
    final la = a.computeLuminance();
    final lb = b.computeLuminance();
    final hi = la > lb ? la : lb;
    final lo = la > lb ? lb : la;
    return (hi + 0.05) / (lo + 0.05);
  }

  @override
  State<SigButton> createState() => _SigButtonState();
}

class _SigButtonState extends State<SigButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    return Semantics(
      container: true,
      button: true,
      enabled: enabled,
      label: widget.label,
      excludeSemantics: true,
      // Screen readers activate the button through this action.
      onTap: widget.onPressed,
      child: GestureDetector(
        onTapDown: enabled ? (_) => setState(() => _down = true) : null,
        onTapCancel: () => setState(() => _down = false),
        onTapUp: enabled
            ? (_) {
                setState(() => _down = false);
                widget.onPressed?.call();
              }
            : null,
        child: SizedBox(
          height: widget.height,
          child: switch (widget.kind) {
            SigButtonKind.primary => _primary(enabled),
            SigButtonKind.secondary => _secondary(enabled),
          },
        ),
      ),
    );
  }

  Widget _primary(bool enabled) {
    final p = widget.palette;
    final base = enabled ? (widget.colour ?? p.accent) : p.lockedBody;
    final lip = widget.height * 0.09;
    final shade = Color.lerp(base, p.groove, 0.42) ?? base;
    return Stack(
      children: [
        Positioned.fill(
          top: lip,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: shade,
              borderRadius: BorderRadius.circular(SigRadii.button),
            ),
          ),
        ),
        AnimatedPositioned(
          duration: SigMotion.rotate ~/ 3,
          left: 0,
          right: 0,
          top: _down ? lip * 0.8 : 0,
          bottom: _down ? lip * 0.2 : lip,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(SigRadii.button),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color.lerp(base, p.core, 0.18) ?? base, base],
              ),
            ),
            child: _content(SigButton.labelOn(base, p)),
          ),
        ),
      ],
    );
  }

  Widget _secondary(bool enabled) {
    final p = widget.palette;
    final ink = enabled ? p.text : p.textMuted;
    return AnimatedScale(
      duration: SigMotion.rotate ~/ 3,
      scale: _down ? 0.97 : 1,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: _down ? p.surfaceHigh : p.surface,
          borderRadius: BorderRadius.circular(SigRadii.button),
          border: Border.all(color: p.textMuted, width: 2),
        ),
        child: _content(ink),
      ),
    );
  }

  Widget _content(Color ink) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 12),
    child: Center(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.icon case final icon?) ...[icon, const SizedBox(width: 8)],
          // Long labels and large text scale down, never clip.
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                widget.label,
                maxLines: 1,
                style: SigType.button.copyWith(color: ink),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
