import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snap_circuit/game/events/event_config.dart';

/// Event calendar and balancing (Phase 10, D-063); overridden in tests.
final eventConfigProvider = Provider<EventConfig>(
  (ref) => EventConfig.standard,
);
