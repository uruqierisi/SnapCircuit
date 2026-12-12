import 'package:snap_circuit/game/circuit/channel_id.dart';
import 'package:snap_circuit/game/circuit/terminal_anchor.dart';

/// A power source feeding [channel] into the board at [anchor].
final class PowerSource {
  const PowerSource({
    required this.id,
    required this.anchor,
    this.channel = ChannelId.primary,
  });

  /// Stable identifier, unique among the puzzle's sources.
  final String id;
  final TerminalAnchor anchor;
  final ChannelId channel;

  @override
  bool operator ==(Object other) =>
      other is PowerSource &&
      other.id == id &&
      other.anchor == anchor &&
      other.channel == channel;

  @override
  int get hashCode => Object.hash(id, anchor, channel);

  @override
  String toString() => 'PowerSource($id @$anchor ch${channel.value})';
}
