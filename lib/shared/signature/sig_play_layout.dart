import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/shared/signature/sig_boosters.dart';
import 'package:snap_circuit/shared/signature/sig_hud.dart';
import 'package:snap_circuit/shared/signature/sig_layers.dart';
import 'package:snap_circuit/shared/signature/sig_play_backdrop.dart';
import 'package:snap_circuit/shared/signature/sig_widgets.dart';

/// The Signature gameplay composition, shared by the game and the design
/// lab: a fixed column of HUD, board area and booster tray, with result
/// panels on their own layer. When a panel rises, [lift] glides the board
/// assembly above it, so the panel never covers a tile or device.
class SigPlayLayout extends StatelessWidget {
  const SigPlayLayout({
    required this.palette,
    required this.hud,
    required this.board,
    required this.lift,
    required this.liftTransform,
    required this.results,
    this.stackKey,
    this.liftKey,
    this.caption,
    this.tray,
    this.companion,
    this.still = true,
    super.key,
  });

  final SignaturePalette palette;
  final Widget hud;

  /// The board itself (gesture layer over the game widget).
  final Widget board;
  final Animation<double> lift;

  /// The board transform for an area of that size, the screen height
  /// below its top and the bottom safe-area inset.
  final Matrix4 Function(Size area, double below, double inset) liftTransform;
  final Widget results;
  final Key? stackKey;
  final Key? liftKey;
  final String? caption;

  /// The booster tray; null hides it.
  final Widget? tray;

  /// Drawn over the board area of the given size, under the results
  /// (Ohmi beside play, Phase 18F); it places itself clear of the board.
  final Widget Function(Size area)? companion;

  /// Reduced motion: the ambient backdrop holds still.
  final bool still;

  /// Height of the tray band (toolbar plus its tag line).
  static const double trayHeight = SigToolbar.height + 32;

  /// HUD and tray scale for an available height: 1 on compact phones,
  /// up to 1.16 on tall ones, so spare height goes to larger controls
  /// rather than empty bands.
  static double chromeScale(double height) =>
      (1 + (height - 720) / 140 * 0.16).clamp(1.0, 1.16);

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final t = tray;
    // Read outside the SafeArea: inside it the system insets are zero, and
    // the result lift then thought the board had the status bar and the
    // bottom inset to spare (Phase 18 emulator QA: stars over the board).
    final insets = MediaQuery.paddingOf(context);
    return Stack(
      key: stackKey,
      children: [
        Positioned.fill(
          child: SigPlayBackdrop(palette: p, still: still),
        ),
        SafeArea(
          child: LayoutBuilder(
            builder: (context, box) {
              final k = chromeScale(box.maxHeight);
              return Column(
                children: [
                  SigScaled(scale: k, height: SigHud.height, child: hud),
                  Expanded(
                    child: _boardArea(
                      context,
                      top: insets.top + SigHud.height * k,
                      inset: insets.bottom,
                    ),
                  ),
                  if (t != null)
                    SigScaled(scale: k, height: trayHeight, child: t),
                ],
              );
            },
          ),
        ),
        results,
      ],
    );
  }

  Widget _boardArea(
    BuildContext context, {
    required double top,
    required double inset,
  }) {
    final text = caption;
    final screen = MediaQuery.sizeOf(context).height;
    return Stack(
      children: [
        if (companion case final c?)
          Positioned.fill(
            child: LayoutBuilder(builder: (context, box) => c(box.biggest)),
          ),
        Positioned.fill(
          child: LayoutBuilder(
            builder: (context, box) => AnimatedBuilder(
              animation: lift,
              builder: (context, child) => Transform(
                key: liftKey,
                transform: liftTransform(box.biggest, screen - top, inset),
                child: child,
              ),
              child: board,
            ),
          ),
        ),
        if (text != null)
          Positioned(
            left: 24,
            right: 24,
            top: 4,
            // Never blocks a tap on the tile underneath.
            child: IgnorePointer(
              child: Center(
                child: SigCaption(palette: palette, text: text),
              ),
            ),
          ),
      ],
    );
  }
}
