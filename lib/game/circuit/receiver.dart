import 'package:snap_circuit/game/circuit/channel_id.dart';
import 'package:snap_circuit/game/circuit/terminal_anchor.dart';

/// Gameplay kind of a receiver device (GDD §12). Presentation decides how
/// each kind looks and animates.
enum DeviceKind {
  lamp,
  robot,
  fan,
  battery;

  /// Parses a [name] such as `lamp`. Throws a [FormatException] otherwise.
  static DeviceKind fromName(String name) {
    for (final kind in values) {
      if (kind.name == name) return kind;
    }
    throw FormatException('Unknown device kind', name);
  }
}

/// A device that must be powered by a source of [channel] through [anchor].
final class Receiver {
  const Receiver({
    required this.id,
    required this.kind,
    required this.anchor,
    this.channel = ChannelId.primary,
    this.required = true,
  });

  /// Stable identifier, unique among the puzzle's receivers.
  final String id;
  final DeviceKind kind;
  final TerminalAnchor anchor;
  final ChannelId channel;

  /// Whether powering this receiver is needed to win the level.
  final bool required;

  @override
  bool operator ==(Object other) =>
      other is Receiver &&
      other.id == id &&
      other.kind == kind &&
      other.anchor == anchor &&
      other.channel == channel &&
      other.required == required;

  @override
  int get hashCode => Object.hash(id, kind, anchor, channel, required);

  @override
  String toString() =>
      'Receiver($id ${kind.name} @$anchor ch${channel.value}'
      '${required ? '' : ' optional'})';
}
