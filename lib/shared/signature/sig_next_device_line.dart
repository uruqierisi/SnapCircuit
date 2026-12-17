import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';

/// "NEXT DEVICE · NAME · LEVEL n" on one line (Phase 18.11): only the
/// device name may shorten on a narrow screen, never the level. When
/// the line is too long the word DEVICE goes first.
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
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final tail = ' · LEVEL $level';
      final scale = MediaQuery.textScalerOf(context);
      double width(String text) {
        final painter = TextPainter(
          text: TextSpan(text: text, style: style),
          textDirection: TextDirection.ltr,
          textScaler: scale,
          maxLines: 1,
        )..layout();
        final w = painter.width;
        painter.dispose();
        return w;
      }

      final upper = name.toUpperCase();
      final full = 'NEXT DEVICE · $upper';
      // Phase 18 emulator QA: at 360 dp half the names were cut. The
      // word DEVICE gives way first, then the name ellipsises.
      final head = width(full + tail) <= box.maxWidth ? full : 'NEXT · $upper';
      return Row(
        children: [
          Flexible(
            child: Text(
              head,
              style: style,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Text(tail, style: style, maxLines: 1),
        ],
      );
    },
  );
}

/// Label style helper kept with the line for callers' convenience.
TextStyle sigNextDeviceStyle(Color colour, {double? size}) =>
    SigType.label.copyWith(color: colour, fontSize: size);
