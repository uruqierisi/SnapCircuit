import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Whether Home has appeared since the app started (D-101). The music
/// waits for it, so nothing plays over the splash. Never goes back to
/// false: the splash runs once per launch.
final homeShownProvider = NotifierProvider<HomeShownController, bool>(
  HomeShownController.new,
);

final class HomeShownController extends Notifier<bool> {
  @override
  bool build() => false;

  /// Home's first visible frame is on screen.
  void markShown() => state = true;
}
