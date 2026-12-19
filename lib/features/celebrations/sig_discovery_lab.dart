import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:snap_circuit/app/art/art_assets.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/app/theme/tokens/dimensions.dart';
import 'package:snap_circuit/features/celebrations/celebration_painters.dart';
import 'package:snap_circuit/features/celebrations/celebration_timeline.dart';
import 'package:snap_circuit/features/celebrations/discovery_lab_painter.dart';
import 'package:snap_circuit/features/celebrations/sig_discovery_details.dart';
import 'package:snap_circuit/features/rewards/scene_frame.dart';
import 'package:snap_circuit/game/milestones/milestone.dart';
import 'package:snap_circuit/game/progression/device_roster.dart';
import 'package:snap_circuit/shared/signature/sig_ohmi_actor.dart';

/// Reserved screen regions of the Discovery Lab (Phase 18C Part 2): the
/// heading on top, the details panel at the foot, and the art placed so
/// the device and platform fill the stage between them on every phone.
typedef LabLayout = ({SceneFrame frame, double headerBottom, double panelTop});

/// A new device arrives in Ohmi's Discovery Lab (Phase 18C), full screen
/// in place of the old unlock card: the device stands dark on the
/// activation platform, Ohmi throws the switch, energy runs in from the
/// floor sockets, the lamp and platform light, the device switches on and
/// shows its own activation, then its name, what it does and the real
/// collection progress settle in. [t] is the reveal (CelebrationTimeline);
/// the owner skips it on a tap and queues several devices.
class SigDiscoveryLab extends StatefulWidget {
  const SigDiscoveryLab({
    required this.milestone,
    required this.t,
    required this.time,
    required this.onContinue,
    this.onViewCollection,
    this.position,
    this.still = false,
    super.key,
  });

  final DeviceMilestone milestone;
  final double t;
  final double time;
  final VoidCallback onContinue;
  final VoidCallback? onViewCollection;

  /// "1 OF 2" when several devices are queued.
  final String? position;
  final bool still;

  static OhmiAct actAt(double t) => t < CelebrationTimeline.chargeStart
      ? OhmiAct.watch
      : t < CelebrationTimeline.ignite
      ? OhmiAct.operate
      : t < 0.8
      ? OhmiAct.discover
      : OhmiAct.proud;

  /// Image fractions spanned by the device's top and the platform's foot.
  static const double artTop = 0.27;
  static const double artFoot = 0.58;

  /// Where the lab art goes on a [size] screen with [pad] safe insets.
  static LabLayout layoutFor(Size size, EdgeInsets pad, TextScaler text) {
    // Position line and the gold heading pill (measured: 62 dp of text
    // at scale 1), plus a gap.
    final headerBottom = pad.top + Space.md + text.scale(64) + Space.xs;
    final panel =
        SigDiscoveryDetails.fixedHeight +
        text.scale(SigDiscoveryDetails.textHeight) +
        pad.bottom +
        Space.md;
    final panelTop = size.height - panel;
    final stage = math.max(1.0, panelTop - Space.sm - headerBottom);
    const aspect = SceneFixtures.portraitAspect;
    final cover = math.max(size.height, size.width / aspect);
    // As large as covering the screen allows, small enough that the
    // device and platform fit the stage. Only a very short stage (small
    // phone, large text) makes it narrower than the screen; the backdrop
    // then fades out at the sides.
    final h = math.max(
      size.width * 0.7 / aspect,
      math.min(cover, stage / (artFoot - artTop)),
    );
    final mid = (headerBottom + panelTop - Space.sm) / 2;
    final top = math.min(0.0, mid - (artTop + artFoot) / 2 * h);
    final w = h * aspect;
    return (
      frame: SceneFrame.fromRect(
        Rect.fromLTWH((size.width - w) / 2, top, w, h),
      ),
      headerBottom: headerBottom,
      panelTop: panelTop,
    );
  }

  @override
  State<SigDiscoveryLab> createState() => _SigDiscoveryLabState();
}

class _SigDiscoveryLabState extends State<SigDiscoveryLab> {
  ui.Image? _art;
  ImageStream? _stream;
  late final ImageStreamListener _listener = ImageStreamListener(
    (info, _) {
      if (mounted) setState(() => _art = info.image);
    },
    onError: (_, _) {}, // The drawn device stands in.
  );

  DeviceModel get _device => widget.milestone.device;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _resolve();
  }

  @override
  void didUpdateWidget(SigDiscoveryLab old) {
    super.didUpdateWidget(old);
    if (old.milestone.device != _device) {
      _art = null;
      _resolve();
    }
  }

  /// The device's full 384 px illustration (the board cache is 224 px,
  /// too soft at the lab's size).
  void _resolve() {
    final stream = AssetImage(ArtAssets.device(_device))
        .resolve(createLocalImageConfiguration(context));
    if (stream.key == _stream?.key) return;
    _stream?.removeListener(_listener);
    _stream = stream..addListener(_listener);
  }

  @override
  void dispose() {
    _stream?.removeListener(_listener);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const p = SignaturePalette.darkMode;
    final w = widget;
    final t = w.t;
    final pad = MediaQuery.paddingOf(context);
    final text = MediaQuery.textScalerOf(context);
    return Material(
      color: p.backgroundTop,
      child: LayoutBuilder(
        builder: (context, box) {
          final size = box.biggest;
          final l = SigDiscoveryLab.layoutFor(size, pad, text);
          final f = l.frame;
          final foot = f.at(0, SigDiscoveryLab.artFoot).dy;
          final ohmi = math.min(
            150.0,
            math.min(size.width * 0.34, (foot - l.headerBottom) * 0.62),
          );
          final drawn = deviceArt(_device, p);
          return Stack(
            children: [
              Positioned.fill(
                child: SceneBackdrop(
                  scene: 'discovery_lab',
                  top: 0.25,
                  bottom: 0.7,
                  placed: f.image,
                ),
              ),
              Positioned.fill(
                child: CustomPaint(
                  painter: DiscoveryLabPainter(
                    frame: f,
                    t: t,
                    time: w.time,
                    art: switch (_art) {
                      final image? => imageArt(image, drawn),
                      null => drawn,
                    },
                    extentFraction: _art == null ? 0.18 : 0.15,
                    style: labStyleOf(_device),
                    colour: p.energyOf(0),
                    warm: p.gold,
                  ),
                ),
              ),
              Positioned(
                left: -ohmi * 0.06,
                top: foot - ohmi * 1.02,
                child: ExcludeSemantics(
                  child: SigOhmiActor(
                    act: SigDiscoveryLab.actAt(t),
                    height: ohmi,
                    time: w.time,
                    look: const Offset(0.9, -0.3),
                    still: w.still,
                  ),
                ),
              ),
              Positioned(
                left: Space.lg,
                right: Space.lg,
                top: pad.top + Space.md,
                child: _heading(p),
              ),
              Positioned(
                left: Space.lg,
                right: Space.lg,
                top: l.panelTop,
                child: SigDiscoveryDetails(
                  milestone: w.milestone,
                  t: t,
                  onContinue: w.onContinue,
                  onViewCollection: w.onViewCollection,
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _heading(SignaturePalette p) => Column(
    children: [
      if (widget.position case final pos?)
        Text(pos, style: SigType.label.copyWith(color: p.textMuted)),
      const SizedBox(height: Space.xs),
      Container(
        padding: const EdgeInsets.symmetric(
          horizontal: Space.md,
          vertical: Space.xs,
        ),
        decoration: BoxDecoration(
          color: p.surface.withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(SigRadii.chip),
          border: Border.all(color: p.gold, width: 1.5),
        ),
        child: Text(
          'NEW DEVICE DISCOVERED',
          textAlign: TextAlign.center,
          style: SigType.label.copyWith(
            color: p.gold,
            letterSpacing: 2,
            fontSize: 15,
          ),
        ),
      ),
    ],
  );
}
