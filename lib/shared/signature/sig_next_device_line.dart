import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';

/// "NEXT DEVICE · NAME · LEVEL n" on one line (Phase 18.11): only the
/// device name may shorten on a narrow screen, never the level.
class SigNextDeviceLine extends StatelessWidget {
  const SigNextDeviceLine({
    required this.name,
    required this.level,
    required this.style,
    super.key,
  });

  final String name;
  final int level;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Flexible(
        child: Text(
          'NEXT DEVICE · ${name.toUpperCase()}',
          style: style,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      Text(' · LEVEL $level', style: style, maxLines: 1),
    ],
  );
}

/// Label style helper kept with the line for callers' convenience.
TextStyle sigNextDeviceStyle(Color colour, {double? size}) =>
    SigType.label.copyWith(color: colour, fontSize: size);
