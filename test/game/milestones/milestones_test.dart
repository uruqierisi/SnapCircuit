import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/economy/economy_config.dart';
import 'package:snap_circuit/game/events/event_config.dart';
import 'package:snap_circuit/game/events/events_state.dart';
import 'package:snap_circuit/game/levels/campaign.dart';
import 'package:snap_circuit/game/milestones/milestone.dart';
import 'package:snap_circuit/game/progression/device_roster.dart';
import 'package:snap_circuit/game/progression/player_celebrations.dart';
import 'package:snap_circuit/game/progression/player_state.dart';
import 'package:snap_circuit/game/progression/progress_state.dart';
import 'package:snap_circuit/game/save/save_codec.dart';

void main() {
  final campaign = Campaign.parse(
    File('assets/levels/campaign_v1.json').readAsStringSync(),
  );
  const events = EventConfig.standard;

  /// A player who has cleared levels 1…[cleared] with [stars] each.
  PlayerState cleared(
    int cleared, {
    int stars = 2,
    EventsState eventState = EventsState.empty,
    Set<String> celebrated = const {},
  }) {
    final fresh = PlayerState.initial(EconomyConfig.standard, nowMs: 0);
    return fresh.copyWith(
      progress: ProgressState(
        unlockedLevel: (cleared + 1).clamp(1, campaign.levels.length),
        bestStars: {
          for (var n = 1; n <= cleared; n++) campaign.byNumber(n)!.id: stars,
        },
      ),
      events: eventState,
      celebrated: celebrated,
    );
  }

  List<String> keys(PlayerState p) =>
      p.pendingCelebrations(campaign, events).map((m) => m.key).toList();

  test('a new player has nothing to celebrate', () {
    expect(keys(cleared(0)), isEmpty);
    expect(keys(cleared(9)), isEmpty, reason: 'no milestone level yet');
  });

  test('clearing a sector milestone unlocks a device and the next sector, '
      'device first', () {
    final p = cleared(10);
    final pending = p.pendingCelebrations(campaign, events);
    expect(pending.map((m) => m.key), ['device:lamp', 'sector:1']);
    final device = pending.first as DeviceMilestone;
    expect(device.device, DeviceModel.lamp);
    expect(device.collected, 1);
    expect(device.total, 10);
    final sector = pending.last as SectorMilestone;
    expect(sector.firstLevel, 11);
    expect(sector.lastLevel, 20);
    expect(sector.sectors, 10);
    expect(sector.featured, DeviceModel.robot);
  });

  test('each milestone is presented once, and replays never repeat it', () {
    var p = cleared(10);
    p = p.markCelebrated(p.pendingCelebrations(campaign, events));
    expect(keys(p), isEmpty);
    // Replaying level 10 for more stars changes nothing.
    final replayed = p.copyWith(
      progress: ProgressState(
        unlockedLevel: 11,
        bestStars: {...p.progress.bestStars, campaign.byNumber(10)!.id: 3},
      ),
    );
    expect(keys(replayed), isEmpty);
    // The next sector milestone is new.
    final later = cleared(20, celebrated: p.celebrated);
    expect(keys(later), ['device:robot', 'sector:2']);
    final second =
        later.pendingCelebrations(campaign, events).first as DeviceMilestone;
    expect(second.collected, 2, reason: 'actual collection progress');
  });

  test('presented celebrations survive a save round trip', () {
    var p = cleared(10);
    p = p.markCelebrated(p.pendingCelebrations(campaign, events));
    final loaded = SaveCodec.decodeText(SaveCodec.encodeText(p), campaign);
    expect(loaded.state.celebrated, {'device:lamp', 'sector:1'});
    expect(keys(loaded.state), isEmpty);
  });

  test('a completed event is celebrated once; gone events are pruned', () {
    final reactor = events.scheduledOn(20440).first;
    final done = EventsState({
      reactor.id: EventProgress(value: reactor.template.finalTarget),
    });
    var p = cleared(3, eventState: done);
    expect(keys(p), ['event:${reactor.id}']);
    expect(
      (p.pendingCelebrations(campaign, events).single as EventMilestoneReached)
          .title,
      reactor.template.title,
    );
    p = p.markCelebrated(p.pendingCelebrations(campaign, events));
    expect(keys(p), isEmpty);
    // Partial progress is not a completion.
    final partial = cleared(
      3,
      eventState: EventsState({reactor.id: const EventProgress(value: 8)}),
    );
    expect(keys(partial), isEmpty);
    // Once the event is pruned from the save, its key goes too.
    final pruned = p
        .copyWith(events: EventsState.empty)
        .markCelebrated(const []);
    expect(pruned.celebrated, isEmpty);
  });

  test('finishing the campaign is celebrated after its last device', () {
    final p = cleared(campaign.levels.length, stars: 3);
    final pending = keys(p);
    expect(pending.last, 'campaign');
    expect(pending.where((k) => k.startsWith('device:')), hasLength(10));
    expect(pending.where((k) => k.startsWith('sector:')), hasLength(9));
    final all = p.pendingCelebrations(campaign, events);
    expect((all.last as CampaignMilestone).stars, campaign.levels.length * 3);
  });
}
