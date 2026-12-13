import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The hub's bottom-navigation destinations, in bar order. Only real
/// features get a tab: Shop and Events join when their phases ship
/// (D-058), which puts Home in the centre of five.
enum SigHubTab {
  home('HOME'),
  levels('LEVELS'),
  devices('DEVICES');

  const SigHubTab(this.label);

  final String label;
}

/// The selected hub tab. Gameplay and other routes sit above the hub, so
/// the selection survives a level and the player returns where they were.
final class HubTabController extends Notifier<SigHubTab> {
  @override
  SigHubTab build() => SigHubTab.home;

  void select(SigHubTab tab) => state = tab;
}

final hubTabProvider = NotifierProvider<HubTabController, SigHubTab>(
  HubTabController.new,
);
