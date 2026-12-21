import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:snap_circuit/game/progression/device_roster.dart';
import 'package:snap_circuit/services/audio/sig_voice.dart';

/// Every moment of Concept D that has sound and haptics.
enum SigSound {
  // Heard on every move: three subtle versions each, in rotation (18F).
  tap('tap', null, 3),
  rotate('rotate', null, 3),
  snap('snap', null, 3),
  connect('connect'),
  junction('junction'),
  disconnect('disconnect'),
  deviceOn('device_on'),
  wrong('wrong'),
  invalid('invalid'),
  booster('booster'),
  victory('victory'),
  failure('failure'),
  star('star'),
  coin('coin'),
  heartLoss('heart_loss'),
  retry('retry'),
  ui('ui'),

  // Reward machines (Phase 18B): the Power Spin, Energy Crates, the
  // store purchase and the shared reward reveal.
  wheelCharge('wheel_charge'),
  wheelTick('wheel_tick'),
  wheelLand('wheel_land'),
  crateLand('crate_land'),
  crateCharge('crate_charge'),
  lockRelease('lock_release'),
  crateOpen('crate_open'),
  rewardReveal('reward_reveal'),
  purchase('purchase'),
  collect('collect'),

  // Phase 18C Part 2: victory by prestige, recovered moves, the delivery
  // belt, the Journey pylon and the Discovery Lab activations.
  victoryHard('victory_hard'),
  victorySuperHard('victory_super_hard'),
  movesGain('moves_gain'),
  deliveryBelt('delivery_belt'),
  pylonCharge('pylon_charge'),
  pylonBurst('pylon_burst'),
  labSwitch('lab_switch'),
  labLamp('lab_lamp'),
  labFan('lab_fan'),
  labGenerator('lab_generator'),
  labRobot('lab_robot'),

  // Phase 18D: chained device activations, low-moves cues and the sector
  // and world milestones.
  deviceChain('device_chain'),
  deviceChainHigh('device_chain_high'),
  movesLow('moves_low'),
  movesLast('moves_last'),
  sectorComplete('sector_complete'),
  worldComplete('world_complete'),

  // Phase 18E: the connection in each energy identity's voice (same
  // loudness as [connect]), and POWER CHARGE.
  connectBlue('connect_blue'),
  connectOrange('connect_orange'),
  connectGreen('connect_green'),
  connectPurple('connect_purple'),
  connectRed('connect_red'),
  connectCyan('connect_cyan'),
  connectGold('connect_gold'),
  connectPink('connect_pink'),
  chargeFill('charge_fill'),
  chargeMilestone('charge_milestone'),
  chargeComplete('charge_complete'),

  // Phase 18F: connection tiers (a long run arriving, several devices
  // at once, the completing move).
  connectLong('connect_long'),
  powerSurge('power_surge'),
  circuitComplete('circuit_complete'),

  // Phase 18F: signature moments (PERFECT has its own gold signature,
  // OVERCHARGED its electric one, the others share a bright accent).
  momentPerfect('moment_perfect'),
  momentOvercharged('moment_overcharged'),
  momentAccent('moment_accent'),

  // An OVERCHARGE cell fills; a Living World object comes on (18F).
  streakStep('streak_step'),
  worldLight('world_light'),

  // Expansion device voices (Phase 17, D-072): played when the device is
  // collected and when its album card opens, never per board activation.
  chargingStationVoice('dev_charging_station', DeviceModel.chargingStation),
  electricMotorVoice('dev_electric_motor', DeviceModel.electricMotor),
  helperDroneVoice('dev_helper_drone', DeviceModel.helperDrone),
  capacitorBankVoice('dev_capacitor_bank', DeviceModel.capacitorBank),
  holoSignVoice('dev_holo_sign', DeviceModel.holoSign),
  teslaCoilVoice('dev_tesla_coil', DeviceModel.teslaCoil),
  robotArmVoice('dev_robot_arm', DeviceModel.robotArm),
  solarRoverVoice('dev_solar_rover', DeviceModel.solarRover),
  plasmaGlobeVoice('dev_plasma_globe', DeviceModel.plasmaGlobe),
  miningDrillVoice('dev_mining_drill', DeviceModel.miningDrill),
  quantumComputerVoice('dev_quantum_computer', DeviceModel.quantumComputer),
  windTurbineVoice('dev_wind_turbine', DeviceModel.windTurbine),
  maglevGyroVoice('dev_maglev_gyro', DeviceModel.maglevGyro),
  satelliteVoice('dev_satellite', DeviceModel.satellite),
  fusionReactorVoice('dev_fusion_reactor', DeviceModel.fusionReactor),
  laserEmitterVoice('dev_laser_emitter', DeviceModel.laserEmitter),
  maintenanceMechVoice('dev_maintenance_mech', DeviceModel.maintenanceMech),
  plasmaTurbineVoice('dev_plasma_turbine', DeviceModel.plasmaTurbine),
  starShuttleVoice('dev_star_shuttle', DeviceModel.starShuttle),
  infinityCoreVoice('dev_infinity_core', DeviceModel.infinityCore);

  const SigSound(this.file, [this.device, this.variants = 1]);

  /// File in `assets/audio/sfx/` (original, synthesised; D-054).
  final String file;

  /// How many versions the sound has (`tap`, `tap_2`, `tap_3`).
  final int variants;

  /// The file of version [i] (0-based).
  String fileOf(int i) =>
      i % variants == 0 ? file : '${file}_${i % variants + 1}';

  /// The expansion device this voice belongs to, if any.
  final DeviceModel? device;

  /// The voice of [d], or null for devices that use [deviceOn].
  static SigSound? voiceOf(DeviceModel d) {
    for (final s in values) {
      if (s.device == d) return s;
    }
    return null;
  }

  /// The haptic that accompanies the sound, if any.
  SigHaptic get haptic => switch (this) {
    // A tick per spoke would buzz the hand; the wheel's ticks are silent
    // to the touch, and its landing carries the haptic.
    tap ||
    rotate ||
    ui ||
    wheelTick ||
    wheelCharge ||
    deliveryBelt ||
    chargeFill ||
    pylonCharge => SigHaptic.none,
    snap || junction || coin || collect || lockRelease => SigHaptic.selection,
    wheelLand || crateOpen || purchase => SigHaptic.medium,
    connect ||
    deviceOn ||
    booster ||
    star ||
    retry ||
    connectLong => SigHaptic.light,
    powerSurge ||
    circuitComplete ||
    momentPerfect ||
    momentOvercharged ||
    momentAccent => SigHaptic.medium,
    streakStep || worldLight => SigHaptic.light,
    disconnect || wrong || invalid || failure => SigHaptic.medium,
    victory ||
    victoryHard ||
    victorySuperHard ||
    pylonBurst ||
    worldComplete ||
    chargeComplete ||
    heartLoss => SigHaptic.heavy,
    sectorComplete => SigHaptic.medium,
    movesLow => SigHaptic.selection,
    _ => SigHaptic.light,
  };

  /// Shortest gap before the same sound may start again: rapid taps
  /// restart a tick instead of stacking a wall of noise.
  Duration get retrigger => switch (this) {
    tap || rotate || snap || junction => const Duration(milliseconds: 45),
    // The wheel's ticks follow its spokes; faster than this they merge.
    wheelTick => const Duration(milliseconds: 30),
    _ => const Duration(milliseconds: 90),
  };
}

enum SigHaptic { none, selection, light, medium, heavy }

/// Where gameplay and navigation moments send their sound and haptic.
abstract interface class SigFeedback {
  void play(SigSound sound);
}

/// No sound and no haptics (tests and tools without a platform).
final class SigFeedbackSilent implements SigFeedback {
  const SigFeedbackSilent();

  @override
  void play(SigSound sound) {}
}

/// Silent feedback for tests and evidence captures; it records what fired.
final class SigFeedbackLog implements SigFeedback {
  final List<SigSound> played = [];

  @override
  void play(SigSound sound) => played.add(sound);
}

/// Where sound and haptics finally go; injectable so tests can observe
/// the settings without a platform audio plugin.
typedef SigAudioOut = Future<void> Function(SigSound sound);
typedef SigHapticOut = Future<void> Function(SigHaptic haptic);

/// Plays the original SFX (`assets/audio/sfx/`) and fires platform
/// haptics, honouring the [sound] and [haptics] switches, a per-sound
/// retrigger gap and a voice cap.
///
/// Each sound is one preloaded [SigVoice] (see [warmUp]); a play only
/// restarts it. A sound whose previous start is still on its way to the
/// platform is coalesced (skipped), so rapid taps never queue platform
/// work behind the frames (Phase 6, D-056).
final class SigFeedbackLive implements SigFeedback {
  SigFeedbackLive({
    this.sound = true,
    this.haptics = true,
    SigAudioOut? audio,
    SigVoiceLoader? voices,
    SigHapticOut? haptic,
    Duration Function()? clock,
  }) : _audioOut = audio,
       _loader = voices ?? AudioplayersVoice.load,
       _hapticOut = haptic ?? _platformHaptic,
       _clock = clock ?? _monotonic;

  bool sound;
  bool haptics;

  /// Most sounds playing at once; extra ones are dropped, not queued.
  static const int maxVoices = 6;

  final SigAudioOut? _audioOut;
  final SigVoiceLoader _loader;
  final SigHapticOut _hapticOut;
  final Duration Function() _clock;
  final Map<SigSound, Duration> _lastStart = {};
  final Set<Future<void>> _pending = {};
  final Set<SigSound> _starting = {};
  final Map<String, Future<SigVoice?>> _voices = {};

  /// The next version of each varied sound (a fixed rotation).
  final Map<SigSound, int> _turn = {};

  static final Stopwatch _watch = Stopwatch()..start();
  static Duration _monotonic() => _watch.elapsed;

  /// Sounds currently starting or playing through this sink.
  int get voices => _pending.length;

  /// Plays skipped because the same sound was still starting.
  int coalesced = 0;

  @override
  void play(SigSound s) {
    if (sound && _mayStart(s)) {
      _starting.add(s);
      final f = (_audioOut ?? _audio)(s);
      _pending.add(f);
      unawaited(
        f.whenComplete(() {
          _pending.remove(f);
          _starting.remove(s);
        }),
      );
    }
    if (haptics && s.haptic != SigHaptic.none) {
      unawaited(_hapticOut(s.haptic));
    }
  }

  bool _mayStart(SigSound s) {
    if (_starting.contains(s)) {
      coalesced++;
      return false;
    }
    final now = _clock();
    final last = _lastStart[s];
    if (last != null && now - last < s.retrigger) return false;
    if (_pending.length >= maxVoices) return false;
    _lastStart[s] = now;
    return true;
  }

  /// Loads every sound ahead of play, one after another, so the first
  /// tap of a level does not pay for loading.
  /// Device voices are rare and load on first play.
  Future<void> warmUp() async {
    for (final s in SigSound.values.where((s) => s.device == null)) {
      for (var i = 0; i < s.variants; i++) {
        await _voice(s.fileOf(i));
      }
    }
  }

  Future<SigVoice?> _voice(String file) async {
    final voice = await (_voices[file] ??= _load(file));
    // A failed load is retried on the next play: a slow first load (seen
    // on the emulator) must not silence the sound for the whole session.
    if (voice == null) unawaited(_voices.remove(file));
    return voice;
  }

  Future<SigVoice?> _load(String file) async {
    try {
      return await _loader(file);
    } on Exception catch (e) {
      debugPrint('Audio unavailable: $file ($e)');
      return null;
    }
  }

  Future<void> _audio(SigSound s) async {
    final turn = _turn[s] ?? 0;
    _turn[s] = turn + 1;
    final file = s.fileOf(turn);
    final voice = await _voice(file);
    if (voice == null || !sound) return;
    try {
      await voice.start();
    } on Exception catch (e) {
      debugPrint('Audio failed: $file ($e)');
    }
  }

  /// Stops every sound now (the app went to the background).
  Future<void> stopAll() async {
    for (final voice in await _loaded()) {
      try {
        await voice.stop();
      } on PlatformException catch (e) {
        debugPrint('Audio stop failed: ${e.message}');
      }
    }
  }

  /// Releases every voice (call when the app or lab closes).
  Future<void> dispose() async {
    await Future.wait(List.of(_pending));
    final voices = await _loaded();
    _voices.clear();
    await Future.wait(voices.map((v) => v.dispose()));
  }

  Future<List<SigVoice>> _loaded() async => [
    for (final v in await Future.wait(List.of(_voices.values))) ?v,
  ];

  /// Platform haptics; platforms without a vibrator ignore the call.
  static Future<void> _platformHaptic(SigHaptic h) => switch (h) {
    SigHaptic.none => Future.value(),
    SigHaptic.selection => HapticFeedback.selectionClick(),
    SigHaptic.light => HapticFeedback.lightImpact(),
    SigHaptic.medium => HapticFeedback.mediumImpact(),
    SigHaptic.heavy => HapticFeedback.heavyImpact(),
  };
}
