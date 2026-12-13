import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/game/boosters/booster_type.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/shared/signature/booster_label.dart';
import 'package:snap_circuit/shared/signature/sig_booster_art.dart';
import 'package:snap_circuit/shared/signature/sig_icons.dart';
import 'package:snap_circuit/shared/signature/sig_ink.dart';

/// Visual state of one booster slot. Rules live in the engine
/// (`PlayerBoosters`); the slot only shows what it decided.
enum SigToolState {
  available,
  selected,
  pressed,
  unavailable,
  empty,
  activating,

  /// Production before boosters work: shown, never usable (D-055).
  notYet,
}

/// One booster slot as the preview shows it.
final class SigTool {
  /// What each booster does (GDD §12): the selection caption, the
  /// long-press tooltip and the accessibility hint.
  static String describe(BoosterType b) => switch (b) {
    BoosterType.hammer => 'HAMMER · tap a wrong tile to snap it right',
    BoosterType.hint => 'HINT · the tile to turn lights up',
    BoosterType.freeTurn => 'FREE TURN · your next turn costs no move',
    BoosterType.undo => 'UNDO · reverts your last turn',
    BoosterType.shuffle => 'SHUFFLE · re-orients the unlocked tiles',
  };

  const SigTool(
    this.booster, {
    this.state = SigToolState.available,
    this.count = 0,
    this.free = false,
    this.price,
    this.affordable = true,
    this.unlockAt,
  });

  final BoosterType booster;
  final SigToolState state;

  /// Uses left: owned boosters, or free uses when [free].
  final int count;
  final bool free;

  /// Coin price when [state] is [SigToolState.empty] (from the config).
  final int? price;
  final bool affordable;

  /// Unlock level when [state] is [SigToolState.unavailable].
  final int? unlockAt;

  BoosterType get type => switch (booster) {
    BoosterType.hammer => BoosterType.hammer,
    BoosterType.hint => BoosterType.hint,
    BoosterType.freeTurn => BoosterType.freeTurn,
    BoosterType.undo => BoosterType.undo,
    BoosterType.shuffle => BoosterType.shuffle,
  };

  /// Price and unlock level come from the real [EconomyConfig] (read only).
  int get cost => price ?? EconomyConfig.standard.boosterCost(type);
  int get unlockLevel =>
      unlockAt ?? EconomyConfig.standard.boosterUnlockLevels[type] ?? 1;

  /// The documented state of this tool at [level] with [count] in stock.
  static SigTool at(
    BoosterType b,
    int level,
    int count, {
    bool selected = false,
  }) {
    final t = SigTool(b);
    final unlocked = EconomyConfig.standard.isBoosterUnlocked(t.type, level);
    return SigTool(
      b,
      count: count,
      state: !unlocked
          ? SigToolState.unavailable
          : selected
          ? SigToolState.selected
          : count <= 0
          ? SigToolState.empty
          : SigToolState.available,
    );
  }
}

/// Concept D booster tray: five tool sockets. In the design lab the tray
/// is a non-interactive preview (marked as such by the caller).
class SigToolbar extends StatelessWidget {
  const SigToolbar({
    required this.palette,
    required this.tools,
    this.time = 0,
    this.onTap,
    super.key,
  });

  final SignaturePalette palette;
  final List<SigTool> tools;
  final double time;

  /// Called with the tapped booster; null makes the tray inert (lab).
  final void Function(BoosterType booster)? onTap;

  static const double height = 98;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Row(
        children: [
          for (final t in tools)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: GestureDetector(
                  onTap: onTap == null ? null : () => onTap?.call(t.booster),
                  child: SigToolSlot(palette: palette, tool: t, time: time),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

/// One booster socket with its artwork, stock or price, and label.
class SigToolSlot extends StatelessWidget {
  const SigToolSlot({
    required this.palette,
    required this.tool,
    this.time = 0,
    this.artSize = 40,
    super.key,
  });

  final SignaturePalette palette;
  final SigTool tool;
  final double time;
  final double artSize;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final s = tool.state;
    final colour = SigBoosterArt.colourOf(tool.booster, p);
    final lift = switch (s) {
      SigToolState.selected || SigToolState.activating => -6.0,
      SigToolState.pressed => 3.0,
      _ => 0.0,
    };
    final dim = s == SigToolState.unavailable || s == SigToolState.notYet;
    final ring = switch (s) {
      SigToolState.selected || SigToolState.activating => p.hint,
      _ => p.surfaceEdge,
    };
    final semantic = switch (s) {
      SigToolState.unavailable => 'locked until level ${tool.unlockLevel}',
      SigToolState.notYet => 'not available yet',
      SigToolState.empty =>
        '${tool.cost} coins${tool.affordable ? '' : ', not enough coins'}',
      SigToolState.selected => 'selected, tap to cancel',
      SigToolState.activating => 'working',
      _ => tool.free ? '${tool.count} free' : '${tool.count} left',
    };
    return Tooltip(
      message: s == SigToolState.notYet
          ? '${SigTool.describe(tool.booster)}\nArrives in a future update'
          : SigTool.describe(tool.booster),
      excludeFromSemantics: true,
      triggerMode: TooltipTriggerMode.longPress,
      child: Semantics(
        container: true,
        label: '${tool.booster.label}, $semantic',
        hint: SigTool.describe(tool.booster),
        excludeSemantics: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Transform.translate(
              offset: Offset(0, lift),
              child: AspectRatio(
                aspectRatio: 1.05,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(SigRadii.tool),
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: dim
                                ? [p.surfaceHigh, p.surfaceHigh]
                                : [
                                    Color.lerp(
                                          p.surface,
                                          colour,
                                          p.dark ? 0.22 : 0.1,
                                        ) ??
                                        p.surface,
                                    p.surface,
                                  ],
                          ),
                          border: Border.all(
                            color: ring,
                            width: s == SigToolState.selected ? 3 : 1.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: s == SigToolState.selected
                                  ? p.hint.withValues(alpha: 0.5)
                                  : p.shadow,
                              blurRadius: s == SigToolState.selected ? 14 : 4,
                              offset: Offset(
                                0,
                                s == SigToolState.pressed ? 1 : 3,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Center(
                      child: Opacity(
                        opacity: dim ? 0.35 : 1,
                        child: SigArt(
                          size: artSize,
                          draw: (c) => SigBoosterArt.paint(
                            c,
                            p,
                            tool.booster,
                            active:
                                s == SigToolState.activating ||
                                    s == SigToolState.selected
                                ? 1
                                : 0,
                            time: time,
                          ),
                        ),
                      ),
                    ),
                    if (s == SigToolState.activating)
                      Positioned.fill(
                        child: _Burst(palette: p, colour: colour, time: time),
                      ),
                    Positioned(
                      right: -4,
                      top: -6,
                      child: _Corner(palette: p, tool: tool),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 5),
            Text(
              tool.booster.label.toUpperCase(),
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.visible,
              style: SigType.label.copyWith(
                color: dim ? p.textMuted.withValues(alpha: 0.7) : p.text,
                fontSize: 9.5,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The badge in a slot's corner: stock count, coin price, or lock level.
class _Corner extends StatelessWidget {
  const _Corner({required this.palette, required this.tool});

  final SignaturePalette palette;
  final SigTool tool;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final (
      Widget? lead,
      String text,
      Color fill,
      Color ink,
    ) = switch (tool.state) {
      SigToolState.unavailable => (
        SigArt(size: 10, draw: (c) => SigIcons.lock(c, p, p.onAccent)),
        'LV ${tool.unlockLevel}',
        p.lockedBody,
        p.onAccent,
      ),
      SigToolState.notYet => (
        SigArt(size: 10, draw: (c) => SigIcons.lock(c, p, p.onAccent)),
        'SOON',
        p.lockedBody,
        p.onAccent,
      ),
      SigToolState.empty => (
        SigArt(size: 12, draw: (c) => SigIcons.coin(c, p)),
        '${tool.cost}',
        tool.affordable ? p.tray : p.danger,
        tool.affordable ? p.textOnTray : p.onAccent,
      ),
      _ when tool.free => (null, 'FREE ${tool.count}', p.success, p.onAccent),
      _ => (null, '${tool.count}', p.accent, p.onAccent),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      constraints: const BoxConstraints(minWidth: 22, minHeight: 20),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(SigRadii.chip),
        border: Border.all(color: p.surface, width: 2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (lead != null) ...[lead, const SizedBox(width: 3)],
          Text(text, style: SigType.counter.copyWith(color: ink, fontSize: 13)),
        ],
      ),
    );
  }
}

class _Burst extends StatelessWidget {
  const _Burst({
    required this.palette,
    required this.colour,
    required this.time,
  });

  final SignaturePalette palette;
  final Color colour;
  final double time;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: CustomPaint(
      painter: _BurstPainter(palette, colour, (time * 1.5) % 1),
    ),
  );
}

class _BurstPainter extends CustomPainter {
  _BurstPainter(this.p, this.colour, this.k);

  final SignaturePalette p;
  final Color colour;
  final double k;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide * (0.3 + 0.45 * k);
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4 * (1 - k) + 1
        ..color = p.hint.withValues(alpha: 1 - k),
    );
    canvas.drawCircle(
      c,
      r * 0.7,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = colour.withValues(alpha: (1 - k) * 0.8),
    );
  }

  @override
  bool shouldRepaint(_BurstPainter old) => old.k != k;
}
