import 'dart:async';

import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/snap_colors.dart';
import 'package:snap_circuit/app/theme/tokens/dimensions.dart';
import 'package:snap_circuit/features/maintenance/maintenance_summary_table.dart';
import 'package:snap_circuit/services/storage/campaign_reset_service.dart';

/// Temporary owner-only campaign reset screen (D-098). Compiled only into
/// a build made with `--dart-define=SNAP_MAINTENANCE=true`; it runs
/// before the game loads the save, so nothing in memory can overwrite it.
class MaintenanceScreen extends StatefulWidget {
  const MaintenanceScreen({
    required this.service,
    required this.onOpenGame,
    super.key,
  });

  final CampaignResetService service;

  /// Leaves maintenance and starts the game on the saved state.
  final VoidCallback onOpenGame;

  static const String resetLabel = 'RESET CAMPAIGN — KEEP INVENTORY';
  static const String restoreLabel = 'RESTORE ORIGINAL SAVE';
  static const String cancelLabel = 'CANCEL';
  static const String confirmLabel = 'EVERYTHING IS CORRECT';
  static const String openLabel = 'OPEN GAME';

  @override
  State<MaintenanceScreen> createState() => _MaintenanceScreenState();
}

class _MaintenanceScreenState extends State<MaintenanceScreen> {
  ResetStatus? _status;
  String? _message;
  bool _busy = true;

  @override
  void initState() {
    super.initState();
    unawaited(_run(widget.service.status));
  }

  Future<void> _run(Future<ResetStatus> Function() action) async {
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final status = await action();
      if (!mounted) return;
      setState(() => _status = status);
    } on ResetAborted catch (e) {
      if (!mounted) return;
      setState(() => _message = 'Nothing was changed: ${e.reason}.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool> _ask(String title, String body, String yes) async {
    final answer = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text(MaintenanceScreen.cancelLabel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(yes),
          ),
        ],
      ),
    );
    return answer ?? false;
  }

  Future<void> _reset() async {
    final yes = await _ask(
      'Reset the campaign?',
      'Your campaign restarts at level 1. Coins, boosters, lives, '
          'purchases, looks and settings stay exactly as they are. '
          'A backup of your save is made and checked first.',
      'RESET',
    );
    if (yes) await _run(widget.service.reset);
  }

  Future<void> _restore() async {
    final yes = await _ask(
      'Restore the original save?',
      'Your save goes back to exactly how it was before the reset.',
      'RESTORE',
    );
    if (yes) await _run(widget.service.restore);
  }

  Future<void> _confirm() async {
    final yes = await _ask(
      'Keep the reset?',
      'Restoring will no longer be offered. The backup file stays on '
          'the phone.',
      'KEEP',
    );
    if (yes) await _run(widget.service.confirm);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.snapColors;
    final text = Theme.of(context).textTheme;
    final status = _status;
    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: LayoutTokens.maxContentWidth,
            ),
            child: ListView(
              padding: const EdgeInsets.all(Space.lg),
              children: [
                Text('OWNER MAINTENANCE', style: text.headlineSmall),
                const SizedBox(height: Space.xs),
                Text(
                  'Temporary build for a one-time campaign reset. '
                  'Not part of the game.',
                  style: text.bodySmall?.copyWith(color: colors.textMuted),
                ),
                const SizedBox(height: Space.lg),
                if (status != null) ..._statusParts(context, status),
                if (_message case final message?) ...[
                  const SizedBox(height: Space.md),
                  Text(message, style: TextStyle(color: colors.danger)),
                ],
                const SizedBox(height: Space.lg),
                ..._actions(status),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _statusParts(BuildContext context, ResetStatus status) {
    final colors = context.snapColors;
    final before = status.before;
    final showsReset =
        status.phase == ResetPhase.applied ||
        status.phase == ResetPhase.confirmed;
    final heading = switch (status.phase) {
      ResetPhase.none => 'Your save now',
      ResetPhase.applied => 'Reset done. Check your inventory below.',
      ResetPhase.restored => 'Original save restored',
      ResetPhase.confirmed => 'Reset kept',
    };
    return [
      Text(heading, style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: Space.sm),
      Container(
        padding: const EdgeInsets.all(Space.md),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(Radii.panel),
          border: Border.all(color: colors.border),
        ),
        child: MaintenanceSummaryTable(
          now: status.current,
          before: showsReset ? before : null,
        ),
      ),
      if (showsReset && before != null && !before.sameInventory(status.current))
        Padding(
          padding: const EdgeInsets.only(top: Space.sm),
          child: Text(
            'Coins or boosters differ from before: restore the original '
            'save.',
            style: TextStyle(color: colors.danger),
          ),
        ),
    ];
  }

  List<Widget> _actions(ResetStatus? status) {
    final phase = status?.phase;
    final canReset = phase == ResetPhase.none || phase == ResetPhase.restored;
    final idle = !_busy;
    Widget button(String label, VoidCallback? onTap, {bool main = false}) =>
        Padding(
          padding: const EdgeInsets.only(bottom: Space.sm),
          child: SizedBox(
            height: LayoutTokens.minTouchTarget,
            child: main
                ? FilledButton(onPressed: onTap, child: Text(label))
                : OutlinedButton(onPressed: onTap, child: Text(label)),
          ),
        );
    return [
      if (_busy) const LinearProgressIndicator(),
      if (status != null && canReset)
        button(MaintenanceScreen.resetLabel, idle ? _reset : null, main: true),
      if (status?.canRestore ?? false)
        button(MaintenanceScreen.confirmLabel, idle ? _confirm : null),
      // Always shown; enabled while an unconfirmed reset can be undone.
      button(
        MaintenanceScreen.restoreLabel,
        idle && (status?.canRestore ?? false) ? _restore : null,
      ),
      button(
        status == null || canReset
            ? MaintenanceScreen.cancelLabel
            : MaintenanceScreen.openLabel,
        idle ? widget.onOpenGame : null,
      ),
    ];
  }
}
