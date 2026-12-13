import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/tokens/dimensions.dart';
import 'package:snap_circuit/design_lab/art/glyphs.dart';
import 'package:snap_circuit/design_lab/board/lab_board_game.dart';
import 'package:snap_circuit/design_lab/board/lab_scene.dart';
import 'package:snap_circuit/design_lab/concept.dart';
import 'package:snap_circuit/design_lab/ui/lab_backdrop.dart';
import 'package:snap_circuit/design_lab/ui/lab_cards.dart';
import 'package:snap_circuit/design_lab/ui/lab_hud.dart';
import 'package:snap_circuit/design_lab/ui/lab_kit.dart';
import 'package:snap_circuit/design_lab/ui/lab_toolbar.dart';
import 'package:snap_circuit/game/circuit/circuit.dart';

/// Which result state the composition shows.
enum LabOverlay { none, victory, failure, heartLoss }

/// A complete gameplay composition in one concept: HUD, objective, board
/// (Flame), tutorial guidance, booster toolbar preview and result cards.
/// Design lab only; production gameplay is untouched (D-052).
class LabScreen extends StatefulWidget {
  const LabScreen({
    required this.look,
    required this.scene,
    this.overlay = LabOverlay.none,
    this.lives = 5,
    this.coins = 240,
    this.reward = 40,
    this.stars = 3,
    this.armed,
    this.guide,
    this.tutorial,
    this.interactive = false,
    this.onNext,
    super.key,
  });

  final LabLook look;
  final LabScene scene;
  final LabOverlay overlay;
  final int lives;
  final int coins;
  final int reward;
  final int stars;
  final LabBooster? armed;
  final GridPosition? guide;
  final String? tutorial;

  /// Taps rotate tiles (the lab app); evidence screens are static states.
  final bool interactive;
  final VoidCallback? onNext;

  @override
  State<LabScreen> createState() => _LabScreenState();
}

class _LabScreenState extends State<LabScreen> {
  /// Board space given up to a docked result card (card height minus the
  /// toolbar it covers).
  static const double cardReserve = 236;

  late LabBoardGame _game;
  late LabScene _scene;
  late LabOverlay _overlay;

  @override
  void initState() {
    super.initState();
    _reset();
  }

  void _reset() {
    _scene = widget.scene;
    _overlay = widget.overlay;
    _game = LabBoardGame(
      scene: _scene,
      look: widget.look,
      celebrate: _overlay == LabOverlay.victory,
      guide: widget.guide ?? _scene.tutorialCell,
    );
  }

  @override
  void didUpdateWidget(LabScreen old) {
    super.didUpdateWidget(old);
    if (old.scene != widget.scene || old.overlay != widget.overlay) {
      setState(_reset);
    } else if (old.look != widget.look) {
      _game.look = widget.look;
    }
  }

  void _tap(TapUpDetails d) {
    if (!widget.interactive || _overlay != LabOverlay.none) return;
    final pos = _game.tileAt(d.localPosition);
    if (pos == null) return;
    final next = _scene.tap(pos);
    if (identical(next, _scene)) return;
    _game.show(next, turned: pos);
    setState(() {
      _scene = next;
      if (next.solved) {
        _overlay = LabOverlay.victory;
        _game.celebrate = true;
      } else if (next.movesLeft <= 0) {
        _overlay = LabOverlay.failure;
      }
    });
  }

  void _restart() => setState(() {
    _scene = LabScene.start(widget.scene.level);
    _overlay = LabOverlay.none;
    _game.celebrate = false;
    _game.show(_scene);
  });

  List<HudDevice> get _devices => [
    for (final r in _scene.puzzle.receivers)
      if (r.required)
        (
          device: LabScene.deviceOf(r.kind),
          channel: r.channel.value,
          powered: _scene.analysis.receiverState(r.id) == ReceiverState.powered,
        ),
  ];

  @override
  Widget build(BuildContext context) {
    final look = widget.look;
    final p = look.palette;
    final lostLife = _overlay == LabOverlay.heartLoss;
    final lives = lostLife ? widget.lives - 1 : widget.lives;
    final result =
        _overlay == LabOverlay.victory || _overlay == LabOverlay.failure;
    return LabBackdrop(
      look: look,
      child: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                LabHud(
                  look: look,
                  data: LabHudData(
                    level: _scene.level.number,
                    lives: lives,
                    coins: widget.coins,
                    devices: _devices,
                    movesLeft: _scene.movesLeft,
                    moveBudget: _scene.level.moveBudget,
                    lifeJustLost: lostLife,
                  ),
                ),
                if ((widget.tutorial ?? _scene.tutorialText) case final text?)
                  _Tutorial(look: look, text: text),
                Expanded(
                  child: Padding(
                    // A docked result card reserves its height so the
                    // celebrating (or failed) board stays fully visible.
                    padding: EdgeInsets.only(
                      top: Space.sm,
                      bottom: result ? cardReserve : Space.sm,
                    ),
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapUp: _tap,
                      child: GameWidget(game: _game),
                    ),
                  ),
                ),
                LabToolbar(look: look, armed: widget.armed),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: Space.xs),
                  child: LabPreviewTag(
                    look: look,
                    text:
                        '${look.concept.tag} · ${look.concept.title.toUpperCase()} · DESIGN PREVIEW',
                  ),
                ),
              ],
            ),
            if (result)
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: const [0.45, 1],
                        colors: [p.scrim.withValues(alpha: 0), p.scrim],
                      ),
                    ),
                  ),
                ),
              ),
            if (result)
              Positioned(
                left: 0,
                right: 0,
                bottom: Space.lg,
                child: _overlay == LabOverlay.victory
                    ? LabVictoryCard(
                        look: look,
                        level: _scene.level.number,
                        stars: widget.stars,
                        movesUsed: _scene.movesUsed,
                        moveBudget: _scene.level.moveBudget,
                        reward: widget.reward,
                        devices: _devices,
                        onNext: widget.onNext,
                        onReplay: widget.interactive ? _restart : null,
                      )
                    : LabFailureCard(
                        look: look,
                        devices: _devices,
                        lives: widget.lives,
                        onRetry: widget.interactive ? _restart : null,
                      ),
              ),
            if (lostLife)
              Positioned(
                top: LabHud.rowHeight + Space.xs,
                left: Space.xxxl + Space.lg,
                child: _LifeToast(look: look, left: lives),
              ),
          ],
        ),
      ),
    );
  }
}

/// Contextual tutorial line under the HUD.
class _Tutorial extends StatelessWidget {
  const _Tutorial({required this.look, required this.text});

  final LabLook look;
  final String text;

  @override
  Widget build(BuildContext context) {
    final p = look.palette;
    return Padding(
      padding: const EdgeInsets.fromLTRB(Space.lg, Space.sm, Space.lg, 0),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: Space.md,
          vertical: Space.sm,
        ),
        decoration: look.primary(),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            GlyphView(
              look: look,
              parts: Glyphs.booster(LabBooster.hint),
              size: 18,
              tint: p.onAccent,
              emphasis: false,
            ),
            const SizedBox(width: Space.sm),
            Flexible(
              child: Text(
                text,
                style: look.chrome.body.copyWith(
                  color: p.onAccent,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "-1 LIFE" toast shown under the hearts when a retry is paid.
class _LifeToast extends StatelessWidget {
  const _LifeToast({required this.look, required this.left});

  final LabLook look;
  final int left;

  @override
  Widget build(BuildContext context) {
    final p = look.palette;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: Space.md,
        vertical: Space.xs,
      ),
      decoration: look.primary(colour: p.danger),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          GlyphView(
            look: look,
            parts: Glyphs.icon(LabIcon.heart),
            size: 14,
            tint: p.conductorHot,
            emphasis: false,
          ),
          const SizedBox(width: Space.xs),
          Text(
            '−1 LIFE  ·  $left LEFT',
            style: look.chrome.button.copyWith(color: p.conductorHot),
          ),
        ],
      ),
    );
  }
}
