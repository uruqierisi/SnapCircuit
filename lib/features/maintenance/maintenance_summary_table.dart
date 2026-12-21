import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/snap_colors.dart';
import 'package:snap_circuit/app/theme/tokens/dimensions.dart';
import 'package:snap_circuit/game/boosters/booster_type.dart';
import 'package:snap_circuit/game/progression/save_summary.dart';

/// The owner's numbers, alone or before → after a reset (D-098). Each
/// inventory row says whether it was kept.
class MaintenanceSummaryTable extends StatelessWidget {
  const MaintenanceSummaryTable({required this.now, this.before, super.key});

  final SaveSummary now;

  /// The save before the reset; null shows the current save alone.
  final SaveSummary? before;

  static const Map<BoosterType, String> _names = {
    BoosterType.hammer: 'Hammer',
    BoosterType.hint: 'Hint',
    BoosterType.undo: 'Undo',
    BoosterType.shuffle: 'Shuffle',
    BoosterType.freeTurn: 'Free Turn',
  };

  @override
  Widget build(BuildContext context) {
    final b = before;
    final rows = <(String, String Function(SaveSummary), bool)>[
      ('Current level', (s) => '${s.level}', false),
      ('World · sector', (s) => '${s.world} · ${s.sector}', false),
      ('Stars', (s) => '${s.stars}', false),
      ('Levels completed', (s) => '${s.completed}', false),
      ('Coins', (s) => '${s.coins}', true),
      for (final type in BoosterType.values)
        (_names[type]!, (s) => '${s.boosters[type.code] ?? 0}', true),
      ('Lives', (s) => '${s.lives}', true),
    ];
    return Table(
      columnWidths: {
        0: const FlexColumnWidth(3),
        1: const FlexColumnWidth(2),
        if (b != null) 2: const FlexColumnWidth(2),
        if (b != null) 3: const FlexColumnWidth(2),
      },
      children: [
        if (b != null) _row(context, ['', 'BEFORE', 'AFTER', ''], header: true),
        for (final (label, value, kept) in rows)
          _row(context, [
            label,
            if (b != null) value(b),
            value(now),
            if (b != null) _verdict(kept, value(b) == value(now)),
          ]),
      ],
    );
  }

  static String _verdict(bool kept, bool same) {
    if (!kept) return same ? '' : 'reset';
    return same ? 'kept' : 'CHANGED';
  }

  TableRow _row(
    BuildContext context,
    List<String> cells, {
    bool header = false,
  }) {
    final colors = context.snapColors;
    final text = Theme.of(context).textTheme.bodyMedium;
    return TableRow(
      children: [
        for (final (i, cell) in cells.indexed)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: Space.xs),
            child: Text(
              cell,
              maxLines: i == 0 ? 2 : 1,
              softWrap: i == 0,
              overflow: TextOverflow.visible,
              textAlign: i == 0 ? TextAlign.start : TextAlign.end,
              style: text?.copyWith(
                color: switch (cell) {
                  'CHANGED' => colors.danger,
                  'kept' => colors.success,
                  _ when header || i == 0 => colors.textMuted,
                  _ => colors.textPrimary,
                },
                fontWeight: header ? FontWeight.w700 : null,
              ),
            ),
          ),
      ],
    );
  }
}
