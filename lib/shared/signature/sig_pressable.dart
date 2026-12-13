import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/shared/signature/sig_ink.dart';

/// A tappable surface that sinks slightly while pressed (Concept D press
/// feedback). Disabled when [onTap] is null; reduced motion removes the
/// scale but keeps the tap.
class SigPressable extends StatefulWidget {
  const SigPressable({required this.child, required this.onTap, super.key});

  final Widget child;
  final VoidCallback? onTap;

  @override
  State<SigPressable> createState() => _SigPressableState();
}

class _SigPressableState extends State<SigPressable> {
  bool _down = false;

  void _set(bool down) {
    if (_down != down) setState(() => _down = down);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    final still = MediaQuery.disableAnimationsOf(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      onTapDown: enabled ? (_) => _set(true) : null,
      onTapUp: enabled ? (_) => _set(false) : null,
      onTapCancel: enabled ? () => _set(false) : null,
      child: AnimatedScale(
        scale: _down && !still ? 0.96 : 1,
        duration: SigMotion.press,
        child: widget.child,
      ),
    );
  }
}

/// The back control of secondary screens: a round surface button with a
/// chevron, 48 dp touch target.
class SigBackButton extends StatelessWidget {
  const SigBackButton({required this.palette, required this.onTap, super.key});

  final SignaturePalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Semantics(
      container: true,
      button: true,
      label: 'Back',
      onTap: onTap,
      excludeSemantics: true,
      child: SigPressable(
        onTap: onTap,
        child: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(color: p.surface, shape: BoxShape.circle),
          alignment: Alignment.center,
          child: SigArt(
            size: 22,
            draw: (c) => c.drawPath(
              Path()
                ..moveTo(0.3, -0.62)
                ..lineTo(-0.32, 0)
                ..lineTo(0.3, 0.62),
              SigInk(c, p).line(p.text, 0.22),
            ),
          ),
        ),
      ),
    );
  }
}
