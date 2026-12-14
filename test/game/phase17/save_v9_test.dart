import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/economy/lives_state.dart';
import 'package:snap_circuit/game/economy/wallet.dart';
import 'package:snap_circuit/game/levels/campaign_structure.dart';
import 'package:snap_circuit/game/progression/device_roster.dart';
import 'package:snap_circuit/game/progression/journey_state.dart';
import 'package:snap_circuit/game/progression/player_album.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/progress_state.dart';
import 'package:snap_circuit/game/progression/progress_view.dart';
import 'package:snap_circuit/game/progression/rewards_state.dart';
import 'package:snap_circuit/game/progression/spin_state.dart';
import 'package:snap_circuit/game/save/save_migrations.dart';

void main() {
  Map<String, Object?> v8(int completed, {Object? celebrated = const []}) => {
    'saveVersion': 8,
    'progress': {
      'unlockedLevel': completed + 1,
      'bestStars': {
        for (var l = 1; l <= completed; l++) CampaignStructure.levelId(l): 2,
      },
      'attemptCounter': completed,
    },
    'celebrated': celebrated,
    'active': null,
  };

  RewardsState rewardsOf(Map<String, Object?> json) =>
      RewardsState.fromJson(json['rewards']! as Map<String, Object?>);

  test('a new player starts with empty rewards', () {
    final up = migrateSave(v8(0));
    expect(up['saveVersion'], currentSaveVersion);
    expect(rewardsOf(up), RewardsState.empty);
  });

  test('passed nodes become legacy; nothing is paid retroactively', () {
    final r = rewardsOf(migrateSave(v8(1234)));
    expect(r.journey, JourneyState(baseline: 1230, through: 1230));
    expect(r.spin, SpinState.empty);
  });

  test('collected devices count as seen; passed expansions as celebrated', () {
    final up = migrateSave(v8(800, celebrated: const ['sector:1']));
    final r = rewardsOf(up);
    expect(r.seenDevices, {
      ...DeviceModel.original.map((d) => d.name),
      'chargingStation',
      'electricMotor',
    });
    expect(
      up['celebrated'],
      containsAll([
        'sector:1',
        'device:chargingStation',
        'device:electricMotor',
      ]),
    );
    expect(up['celebrated'], isNot(contains('device:helperDrone')));
  });

  test('a save without recorded celebrations stays for the codec to fill', () {
    expect(migrateSave(v8(300, celebrated: null))['celebrated'], isNull);
  });

  test('rewards json round trips and is strict', () {
    final r = RewardsState(
      journey: JourneyState(baseline: 10, through: 30, claimed: {50}),
      spin: const SpinState(lastDay: 9, lastSection: 1, spins: 3),
      seenDevices: {'lamp'},
    );
    expect(RewardsState.fromJson(r.toJson()), r);
    expect(() => RewardsState.fromJson({'journey': {}}), throwsFormatException);
  });

  test('album marks collected, unseen devices as new until opened', () {
    final p = PlayerState(
      progress: ProgressState(
        unlockedLevel: 21,
        bestStars: {
          for (var l = 1; l <= 20; l++) CampaignStructure.levelId(l): 3,
        },
      ),
      wallet: Wallet(balance: 0),
      lives: const LivesState.full(5),
    );
    final view = ProgressView(
      levels: 10000,
      unlockedLevel: 21,
      stars: List.generate(10000, (i) => i < 20 ? 3 : 0),
    );
    expect(p.newDevices(view), 2);
    expect(p.isNewDevice(DeviceModel.lamp, view), isTrue);
    final seen = p.markDeviceSeen(DeviceModel.lamp);
    expect(seen.isNewDevice(DeviceModel.lamp, view), isFalse);
    expect(seen.newDevices(view), 1);
    expect(identical(seen.markDeviceSeen(DeviceModel.lamp), seen), isTrue);
    expect(seen.isNewDevice(DeviceModel.source, view), isFalse);
  });
}
