import 'dart:ui' as ui show Image;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/app/theme/tokens/dimensions.dart';
import 'package:snap_circuit/core/constants/app_constants.dart';
import 'package:snap_circuit/features/menu/intro/intro_painter.dart';
import 'package:snap_circuit/features/menu/intro/intro_timeline.dart';

/// The cinematic startup (D-062), drawn at timeline position [time]:
/// the ElevateUrBox title with a light sweep, circuit traces racing into
/// the official SNAP CIRCUIT logo, sparks and the reveal. It always sits
/// on Midnight Navy, the colour of the native launch window, so the
/// hand-over from Android has no flash.
class SigStartupIntro extends StatelessWidget {
  const SigStartupIntro({
    required this.time,
    this.logo,
    this.still = false,
    super.key,
  });

  /// Timeline position 0…1 (see [IntroTimeline]).
  final ValueListenable<double> time;

  /// The decoded official dark-background logo; null until decoded.
  final ui.Image? logo;

  /// Reduced motion: no sweep, no drift.
  final bool still;

  /// The intro always uses the dark foundation.
  static const SignaturePalette palette = SignaturePalette.darkMode;

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    // System bars match the native launch window (navy, light icons).
    value: SystemUiOverlayStyle.light.copyWith(
      statusBarColor: palette.backgroundTop,
      systemNavigationBarColor: palette.backgroundTop,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
    child: Semantics(
      label:
          '${AppConstants.developerName} presents ${AppConstants.displayName}',
      child: Material(
        color: palette.backgroundTop,
        child: Stack(
          fit: StackFit.expand,
          children: [
            RepaintBoundary(
              child: CustomPaint(
                painter: IntroPainter(palette: palette, time: time, logo: logo),
              ),
            ),
            ValueListenableBuilder<double>(
              valueListenable: time,
              builder: (context, t, _) => _Studio(t: t, still: still),
            ),
          ],
        ),
      ),
    ),
  );
}

class _Studio extends StatelessWidget {
  const _Studio({required this.t, required this.still});

  final double t;
  final bool still;

  @override
  Widget build(BuildContext context) {
    const p = SigStartupIntro.palette;
    final opacity = IntroTimeline.studio(t);
    final website = IntroTimeline.website(t);
    return ExcludeSemantics(
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (opacity > 0)
            Align(
              alignment: const Alignment(0, -0.1),
              child: Transform.translate(
                offset: Offset(0, still ? 0 : IntroTimeline.studioRise(t)),
                child: Opacity(
                  opacity: opacity,
                  child: _Title(sweep: still ? null : IntroTimeline.sweep(t)),
                ),
              ),
            ),
          if (website > 0)
            SafeArea(
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: Space.xl),
                  child: Opacity(
                    opacity: website,
                    child: Text(
                      AppConstants.attribution,
                      style: SigType.body.copyWith(
                        color: p.textMuted,
                        fontSize: 13,
                        letterSpacing: 0.8,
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

/// "ElevateUrBox" with "PRESENTS" under a hairline; [sweep] (0…1) moves
/// a band of light across the name.
class _Title extends StatelessWidget {
  const _Title({required this.sweep});

  final double? sweep;

  @override
  Widget build(BuildContext context) {
    const p = SigStartupIntro.palette;
    final name = Text(
      AppConstants.developerName,
      style: SigType.headline.copyWith(
        fontFamily: SigType.body.fontFamily,
        color: p.text,
        fontSize: 38,
        letterSpacing: 0.4,
        height: 1.1,
      ),
    );
    final s = sweep;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (s == null)
          name
        else
          ShaderMask(
            blendMode: BlendMode.srcATop,
            shaderCallback: (r) => LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [p.text, p.energyOf(0), p.core, p.energyOf(0), p.text],
              stops: [
                for (final d in const [-0.3, -0.12, 0.0, 0.12, 0.3])
                  (s * 1.6 - 0.3 + d).clamp(0.0, 1.0),
              ],
            ).createShader(r),
            child: name,
          ),
        const SizedBox(height: Space.sm),
        Container(
          width: 120,
          height: 1.5,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                p.energyOf(0).withValues(alpha: 0),
                p.energyOf(0),
                p.energyOf(0).withValues(alpha: 0),
              ],
            ),
          ),
        ),
        const SizedBox(height: Space.sm),
        Text(
          'PRESENTS',
          style: SigType.label.copyWith(
            color: p.textMuted,
            fontSize: 13,
            letterSpacing: 5,
          ),
        ),
      ],
    );
  }
}
