import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/features/settings/preferences_controller.dart';
import 'package:snap_circuit/services/audio/music_player.dart';
import 'package:snap_circuit/services/audio/music_scene.dart';

import '../helpers/fake_settings_storage.dart';
import '../helpers/pump_app.dart';
import '../helpers/real_fonts.dart';
import '../helpers/sig_app.dart';

/// Records what the app asks of the music.
final class _FakeMusic implements MusicPlayer {
  final List<String> calls = [];

  bool get playing => calls.isNotEmpty && calls.last == 'play';

  @override
  Future<void> play() async => calls.add('play');

  @override
  Future<void> pause() async => calls.add('pause');

  final List<MusicScene> scenes = [];

  @override
  void setScene(MusicScene scene) => scenes.add(scene);
}

void main() {
  setUpAll(loadRealFonts);

  testWidgets('music plays with Music on and pauses when turned off', (
    tester,
  ) async {
    final music = _FakeMusic();
    await bootToMenu(
      tester,
      extra: [musicPlayerProvider.overrideWithValue(music)],
    );
    expect(music.playing, isTrue);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(MaterialApp)),
    );
    container.read(preferencesControllerProvider.notifier).setMusic(false);
    await pumpFrames(tester);
    expect(music.playing, isFalse);
    container.read(preferencesControllerProvider.notifier).setMusic(true);
    await pumpFrames(tester);
    expect(music.playing, isTrue);
  });

  testWidgets('music stays off when the player turned it off', (tester) async {
    final music = _FakeMusic();
    await bootToMenu(
      tester,
      storage: FakeSettingsStorage({PreferencesController.musicKey: 'false'}),
      extra: [musicPlayerProvider.overrideWithValue(music)],
    );
    expect(music.calls, isNot(contains('play')));
  });

  testWidgets('hiding the app pauses the music; showing it resumes', (
    tester,
  ) async {
    final music = _FakeMusic();
    await bootToMenu(
      tester,
      extra: [musicPlayerProvider.overrideWithValue(music)],
    );
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await pumpFrames(tester);
    expect(music.playing, isFalse);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await pumpFrames(tester);
    expect(music.playing, isTrue);
  });

  testWidgets('a lifecycle change during app teardown is ignored', (
    tester,
  ) async {
    // Seen on the OPPO A72: the app is swapped out of the tree and a
    // lifecycle event arrives before its state is disposed.
    final music = _FakeMusic();
    await bootToMenu(
      tester,
      extra: [musicPlayerProvider.overrideWithValue(music)],
    );
    final calls = music.calls.length;
    await tester.pumpWidget(const _LifecycleOnMount(AppLifecycleState.paused));
    await tester.pumpWidget(const _LifecycleOnMount(AppLifecycleState.resumed));
    expect(tester.takeException(), isNull);
    expect(music.calls.length, calls);
  });

  testWidgets('Settings shows a Music switch that changes only music', (
    tester,
  ) async {
    await bootToMenu(tester);
    await tester.tap(find.bySemanticsLabel('Settings'));
    await pumpFrames(tester, total: const Duration(seconds: 1));
    expect(find.text('Music'), findsOneWidget);
    await tester.tap(find.text('Music'));
    await pumpFrames(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(MaterialApp)),
    );
    final prefs = container.read(preferencesControllerProvider);
    expect((prefs.music, prefs.sound), (false, true));
  });

  testWidgets('the music follows the player: Home, then play, never '
      'restarted (Phase 18F)', (tester) async {
    final music = _FakeMusic();
    await bootToMenu(
      tester,
      extra: [musicPlayerProvider.overrideWithValue(music)],
    );
    expect(music.scenes.last, MusicScene.menu);
    await tapPlay(tester);
    expect(music.scenes.last.home, isFalse);
    expect(music.scenes.last.ducked, isFalse);
    // Changing scene only crossfades: play was asked for once.
    expect(music.calls.where((c) => c == 'play'), hasLength(1));
  });
}

/// Reports [state] to the binding while it is being mounted, that is while
/// the widget it replaced is deactivated but not yet disposed.
final class _LifecycleOnMount extends StatefulWidget {
  const _LifecycleOnMount(this.state);

  final AppLifecycleState state;

  @override
  State<_LifecycleOnMount> createState() => _LifecycleOnMountState();
}

final class _LifecycleOnMountState extends State<_LifecycleOnMount> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.handleAppLifecycleStateChanged(widget.state);
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
