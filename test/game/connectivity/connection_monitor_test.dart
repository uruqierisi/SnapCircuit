import 'package:flutter_test/flutter_test.dart';
import 'package:snap_circuit/game/connectivity/connection_monitor.dart';

void main() {
  const config = ConnectivityConfig.standard;

  ConnectionMonitor fold(ConnectionMonitor m, List<(bool, int)> probes) =>
      probes.fold(
        m,
        (s, p) => s.probed(reachable: p.$1, nowMs: p.$2, config: config),
      );

  test('a failure right after a success waits out the grace period', () {
    final m = fold(const ConnectionMonitor(), [
      (true, 0),
      (false, 1000),
      (false, 4000),
    ]);
    expect(m.status, ConnectionStatus.unstable);
    final later = m.probed(reachable: false, nowMs: 6000, config: config);
    expect(later.status, ConnectionStatus.offline);
    expect(later.failingSinceMs, 1000);
  });

  test('a temporary interruption inside the grace period never goes '
      'offline', () {
    final m = fold(const ConnectionMonitor(), [
      (true, 0),
      (false, 1000),
      (false, 3000),
      (true, 5500),
    ]);
    expect(m.status, ConnectionStatus.online);
    expect(m.failures, 0);
    expect(m.failingSinceMs, isNull);
  });

  test('with no recent success (startup, restart) a failure is offline at '
      'once', () {
    expect(
      fold(const ConnectionMonitor(), [(false, 0)]).status,
      ConnectionStatus.offline,
    );
  });

  test('a clock that moved back restarts the failure run safely', () {
    final m = fold(const ConnectionMonitor(), [(true, 10000), (false, 12000)]);
    final back = m.probed(reachable: false, nowMs: 2000, config: config);
    expect(back.failingSinceMs, 2000);
    expect(back.status, ConnectionStatus.unstable);
  });

  test('offline retries back off and are capped', () {
    final delays = <int>[];
    var m = const ConnectionMonitor();
    for (var i = 0; i < 7; i++) {
      m = m.probed(reachable: false, nowMs: i * 1000, config: config);
      delays.add(m.nextCheckMs(config));
    }
    expect(delays, [3000, 6000, 12000, 15000, 15000, 15000, 15000]);
    expect(
      fold(const ConnectionMonitor(), [(true, 0)]).nextCheckMs(config),
      config.playCheckMs,
    );
  });

  test('a recent success is fresh; an old or future one is not', () {
    final m = fold(const ConnectionMonitor(), [(true, 1000)]);
    expect(m.isFresh(5000, config), isTrue);
    expect(m.isFresh(1000 + config.freshMs, config), isFalse);
    expect(m.isFresh(500, config), isFalse);
    expect(const ConnectionMonitor().isFresh(0, config), isFalse);
  });
}
