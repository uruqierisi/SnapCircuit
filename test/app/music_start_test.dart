import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/features/menu/intro/sig_startup_intro.dart';
import 'package:snap_circuit/features/menu/sig_home_screen.dart';
import 'package:snap_circuit/features/settings/preferences_controller.dart';
import 'package:snap_circuit/services/audio/music_player.dart';
import 'package:snap_circuit/services/audio/music_scene.dart';

import '../helpers/fake_settings_storage.dart';
import '../helpers/pump_app.dart';
import '../helpers/real_fonts.dart';
import '../services/fake_save_store.dart';

/// Records what the app asks of the music.
final class _FakeMusic implements MusicPlayer {
  final List<String> calls = [];

  int get plays => calls.where((c) => c == 'play').length;

  @override
  Future<void> play() async => calls.add('play');

  @override
  Future<void> pause() async => calls.add('pause');

  @override
  void setScene(MusicScene scene) {}
}

/// A save store whose first read waits for [gate].
final class _SlowSaves extends FakeSaveStore {
  final Completer<void> gate = Completer<void>();

  @override
  Future<String?> readPrimary() async {
    await gate.future;
    return super.readPrimary();
  }
}

void _background(WidgetTester tester) {
  for (final s in const [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
  ]) {
    tester.binding.handleAppLifecycleStateChanged(s);
  }
}

void _foreground(WidgetTester tester) {
  for (final s in const [
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]) {
    tester.binding.handleAppLifecycleStateChanged(s);
  }
}

/// Music starts when Home appears, never over the splash (D-101).
void main() {
  setUpAll(loadRealFonts);

  Future<void> launch(
    WidgetTester tester,
    _FakeMusic music, {
    FakeSettingsStorage? storage,
    FakeSaveStore? saves,
  }) => pumpSnapCircuitApp(
    tester,
    storage: storage ?? FakeSettingsStorage(),
    saves: saves,
    extra: [musicPlayerProvider.overrideWithValue(music)],
  );

  Future<void> reachHome(WidgetTester tester) =>
      pumpFrames(tester, total: const Duration(milliseconds: 2600));

  testWidgets('silent through the splash, then one start at Home', (
    tester,
  ) async {
    final music = _FakeMusic();
    await launch(tester, music);
    // Frame by frame: no play may come before Home is in the tree.
    var guard = 0;
    // The route builds offstage for one frame before it fades in.
    final home = find.byType(SigHomePage, skipOffstage: false);
    while (home.evaluate().isEmpty) {
      expect(find.byType(SigStartupIntro), findsOneWidget);
      expect(music.plays, 0);
      await tester.pump(const Duration(milliseconds: 16));
      expect(++guard, lessThan(400), reason: 'Home never appeared');
    }
    await tester.pump(const Duration(milliseconds: 16));
    expect(music.plays, 1);
    await reachHome(tester);
    expect(music.plays, 1);
  });

  testWidgets('a slow save keeps the music waiting: no fixed delay', (
    tester,
  ) async {
    final music = _FakeMusic();
    final saves = _SlowSaves();
    await launch(tester, music, saves: saves);
    await pumpFrames(tester, total: const Duration(seconds: 20));
    expect(find.byType(SigHomeScreen), findsNothing);
    expect(music.plays, 0);
    saves.gate.complete();
    await reachHome(tester);
    expect(find.byType(SigHomeScreen), findsOneWidget);
    expect(music.plays, 1);
  });

  testWidgets('background and back during the splash stays silent', (
    tester,
  ) async {
    final music = _FakeMusic();
    final saves = _SlowSaves();
    await launch(tester, music, saves: saves);
    _background(tester);
    await pumpFrames(tester);
    _foreground(tester);
    await pumpFrames(tester);
    expect(find.byType(SigStartupIntro), findsOneWidget);
    expect(music.plays, 0);
    saves.gate.complete();
    await reachHome(tester);
    expect(music.plays, 1);
  });

  testWidgets('Music off stays silent when Home appears', (tester) async {
    final music = _FakeMusic();
    await launch(
      tester,
      music,
      storage: FakeSettingsStorage({PreferencesController.musicKey: 'false'}),
    );
    await reachHome(tester);
    expect(find.byType(SigHomeScreen), findsOneWidget);
    expect(music.plays, 0);
    // Turning it on afterwards still works.
    ProviderScope.containerOf(tester.element(find.byType(MaterialApp)))
        .read(preferencesControllerProvider.notifier)
        .setMusic(true);
    await pumpFrames(tester);
    expect(music.plays, 1);
  });
}
