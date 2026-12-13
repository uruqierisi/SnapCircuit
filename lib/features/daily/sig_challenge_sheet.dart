import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/features/daily/sig_daily_icons.dart';
import 'package:snap_circuit/features/daily/sig_daily_sheet.dart';
import 'package:snap_circuit/game/daily/daily_challenge.dart';
import 'package:snap_circuit/game/progression/daily_state.dart';
import 'package:snap_circuit/shared/signature/sig_ink.dart';
import 'package:snap_circuit/shared/signature/sig_widgets.dart';

/// What the daily challenge sheet shows.
typedef SigChallengeSheetData = ({
  /// Today's puzzle; null while it is being built.
  DailyPuzzle? puzzle,

  /// Whether today's reward is still available.
  bool rewardOpen,
  int reward,

  /// An unfinished challenge attempt is saved.
  bool inProgress,
  int wins,
});

/// The daily challenge (Phase 9, GDD §14): one puzzle per date, the same
/// for every player, free to play and with no timer. The first win of the
/// day pays the reward; replays are for fun.
class SigChallengeSheet extends StatefulWidget {
  const SigChallengeSheet({
    required this.palette,
    required this.data,
    required this.onPlay,
    required this.onClose,
    super.key,
  });

  final SignaturePalette palette;
  final SigChallengeSheetData data;
  final VoidCallback onPlay;
  final VoidCallback onClose;

  static const List<String> _weekdays = [
    'MONDAY',
    'TUESDAY',
    'WEDNESDAY',
    'THURSDAY',
    'FRIDAY',
    'SATURDAY',
    'SUNDAY',
  ];

  /// "MONDAY 14 DEC 2026"-style date for [day].
  static String dateText(int day) {
    final iso = LocalDay.iso(day).split('-');
    const months = [
      'JAN',
      'FEB',
      'MAR',
      'APR',
      'MAY',
      'JUN',
      'JUL',
      'AUG',
      'SEP',
      'OCT',
      'NOV',
      'DEC',
    ];
    return '${_weekdays[LocalDay.weekday(day)]} ${int.parse(iso[2])} '
        '${months[int.parse(iso[1]) - 1]}';
  }

  @override
  State<SigChallengeSheet> createState() => _SigChallengeSheetState();
}

class _SigChallengeSheetState extends State<SigChallengeSheet> {
  bool _started = false;

  void _play() {
    if (_started) return;
    setState(() => _started = true);
    widget.onPlay();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final d = widget.data;
    final puzzle = d.puzzle;
    final level = puzzle?.level;
    return SigSheetFrame(
      palette: p,
      children: [
        Row(
          children: [
            SigArt(size: 44, draw: (c) => SigDailyIcons.bolt(c, p)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'DAILY CHALLENGE',
                    style: SigType.headline.copyWith(
                      color: p.text,
                      fontSize: 24,
                    ),
                  ),
                  Text(
                    puzzle == null
                        ? 'PREPARING TODAY’S CIRCUIT…'
                        : SigChallengeSheet.dateText(puzzle.day),
                    style: SigType.label.copyWith(color: p.textMuted),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (level != null)
          Semantics(
            label:
                'Board ${level.puzzle.board.rows} by '
                '${level.puzzle.board.cols}, ${level.difficulty.name}, '
                '${level.moveBudget} moves',
            excludeSemantics: true,
            child: Row(
              children: [
                _Fact(
                  palette: p,
                  title: 'BOARD',
                  value:
                      '${level.puzzle.board.rows}×${level.puzzle.board.cols}',
                ),
                const SizedBox(width: 8),
                _Fact(
                  palette: p,
                  title: 'LEVEL',
                  value: level.difficulty.name.toUpperCase(),
                ),
                const SizedBox(width: 8),
                _Fact(palette: p, title: 'MOVES', value: '${level.moveBudget}'),
              ],
            ),
          )
        else
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 18),
            child: Center(child: CircularProgressIndicator()),
          ),
        const SizedBox(height: 14),
        Text(
          d.rewardOpen
              ? 'Win today for +${d.reward} coins. Free to play: '
                    'losing costs no life.'
              : 'Today’s reward is collected. Play again for fun, '
                    'a new circuit arrives tomorrow.',
          textAlign: TextAlign.center,
          style: SigType.body.copyWith(color: p.textMuted),
        ),
        if (d.wins > 0) ...[
          const SizedBox(height: 4),
          Text(
            'Challenges won: ${d.wins}',
            textAlign: TextAlign.center,
            style: SigType.label.copyWith(color: p.text),
          ),
        ],
        const SizedBox(height: 16),
        SigButton(
          palette: p,
          label: d.inProgress ? 'RESUME CHALLENGE' : 'PLAY CHALLENGE',
          onPressed: puzzle == null || _started ? null : _play,
          colour: p.success,
        ),
        const SizedBox(height: 10),
        SigButton.secondary(
          palette: p,
          label: 'CLOSE',
          onPressed: widget.onClose,
        ),
      ],
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({
    required this.palette,
    required this.title,
    required this.value,
  });

  final SignaturePalette palette;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: palette.backgroundTop,
        borderRadius: BorderRadius.circular(SigRadii.chip),
        border: Border.all(color: palette.surfaceEdge),
      ),
      child: Column(
        children: [
          Text(
            title,
            style: SigType.label.copyWith(
              color: palette.textMuted,
              fontSize: 10,
            ),
          ),
          FittedBox(
            child: Text(
              value,
              style: SigType.counter.copyWith(
                color: palette.text,
                fontSize: 18,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
