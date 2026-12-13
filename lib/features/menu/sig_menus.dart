import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/core/constants/app_constants.dart';
import 'package:snap_circuit/shared/signature/sig_widgets.dart';

/// The official logo, unmodified (byte-identical copies of the approved
/// PNGs, D-053, D-055). Light: primary stacked logo (01, transparent). Dark: the
/// dark-background logo (05), whose opaque ground is Midnight Navy, the
/// same colour as the Concept D dark foundation. Only empty margin is
/// cropped; the artwork is never redrawn or recoloured.
class SigLogo extends StatelessWidget {
  const SigLogo({required this.palette, this.width = 260, super.key});

  final SignaturePalette palette;
  final double width;

  static const String light = 'assets/branding/logo/01-primary-logo.png';
  static const String dark = 'assets/branding/logo/05-dark-background-logo.png';

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'SNAP CIRCUIT',
    image: true,
    child: SizedBox(
      width: width,
      height: width * 0.7,
      child: ClipRect(
        child: Image.asset(
          palette.dark ? dark : light,
          fit: BoxFit.cover,
          filterQuality: FilterQuality.medium,
        ),
      ),
    ),
  );
}

/// Mandatory attribution, exact text (`AppConstants.attribution`).
class SigAttribution extends StatelessWidget {
  const SigAttribution({required this.palette, super.key});

  final SignaturePalette palette;

  @override
  Widget build(BuildContext context) => Text(
    AppConstants.attribution,
    style: SigType.body.copyWith(color: palette.textMuted, fontSize: 12),
  );
}

/// Splash: logo on the brand foundation, a charging bar, attribution.
class SigSplash extends StatelessWidget {
  const SigSplash({required this.palette, super.key});

  final SignaturePalette palette;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return ColoredBox(
      color: p.backgroundTop,
      child: SafeArea(
        child: SigClock(
          builder: (context, t) => Column(
            children: [
              const Spacer(flex: 3),
              SigLogo(palette: p, width: 300),
              const SizedBox(height: 28),
              _ChargeBar(palette: p, k: (t / 1.6).clamp(0.0, 1.0)),
              const Spacer(flex: 4),
              SigAttribution(palette: p),
              const SizedBox(height: 18),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChargeBar extends StatelessWidget {
  const _ChargeBar({required this.palette, required this.k});

  final SignaturePalette palette;
  final double k;

  @override
  Widget build(BuildContext context) => Container(
    width: 180,
    height: 10,
    decoration: BoxDecoration(
      color: palette.dark ? palette.surface : palette.surfaceEdge,
      borderRadius: BorderRadius.circular(5),
    ),
    alignment: Alignment.centerLeft,
    child: FractionallySizedBox(
      widthFactor: 0.08 + 0.92 * k,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(5),
          gradient: LinearGradient(
            colors: [palette.accent, palette.energyOf(0)],
          ),
        ),
      ),
    ),
  );
}
