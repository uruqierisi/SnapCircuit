import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

/// Phase 0 environment check: proves Flame boots, renders, and receives
/// input. Contains NO gameplay and will be deleted in Phase 1.
class SmokeTestGame extends FlameGame {
  SmokeTestGame({required this._tileColor});

  static const double tileSize = 96;

  /// Number of taps the probe tile has received. Read by the Flutter UI.
  final ValueNotifier<int> tapCount = ValueNotifier<int>(0);

  Color _tileColor;
  SmokeProbeTile? _tile;

  SmokeProbeTile? get tile => _tile;

  /// Transparent so the Flutter theme background shows through.
  @override
  Color backgroundColor() => const Color(0x00000000);

  @override
  Future<void> onLoad() async {
    final tile = SmokeProbeTile(
      color: _tileColor,
      onTapped: () => tapCount.value++,
    )..position = size / 2;
    _tile = tile;
    await add(tile);
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    _tile?.position = size / 2;
  }

  /// Re-colours the probe when the app theme changes.
  void updateTileColor(Color color) {
    _tileColor = color;
    _tile?.paint.color = color;
  }

  /// Releases Flutter-side resources. Call from the owning widget's dispose.
  void disposeResources() => tapCount.dispose();
}

/// A square that rotates a quarter turn on each tap.
class SmokeProbeTile extends RectangleComponent with TapCallbacks {
  SmokeProbeTile({required Color color, required this._onTapped})
    : super(
        size: Vector2.all(SmokeTestGame.tileSize),
        anchor: Anchor.center,
        paint: Paint()..color = color,
      );

  final VoidCallback _onTapped;

  @override
  void onTapDown(TapDownEvent event) {
    angle = (angle + math.pi / 2) % (2 * math.pi);
    _onTapped();
  }
}
