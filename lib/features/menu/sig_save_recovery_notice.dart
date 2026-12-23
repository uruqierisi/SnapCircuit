import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/features/gameplay/player_controller.dart';
import 'package:snap_circuit/services/storage/save_repository.dart';

/// Whether the save-recovery notice was already shown in this app
/// session (one per launch, whichever hub screen appears first).
final saveRecoveryNoticeShownProvider =
    NotifierProvider<SaveRecoveryNoticeShown, bool>(
      SaveRecoveryNoticeShown.new,
    );

class SaveRecoveryNoticeShown extends Notifier<bool> {
  @override
  bool build() => false;

  void markShown() => state = true;
}

/// What to tell the player about how the save was read, or null when the
/// save was read normally (Phase 18F.1 §3: a save that cannot be read or
/// migrated never turns into a new player silently).
String? saveRecoveryMessage(SaveLoadSource source) => switch (source) {
  SaveLoadSource.fresh || SaveLoadSource.primary => null,
  SaveLoadSource.backup =>
    'Your latest progress could not be read. '
        'The previous save was restored.',
  SaveLoadSource.resetAfterCorruption =>
    'Your saved progress could not be read, so a new game started. '
        'The unreadable save was kept on this device.',
};

/// Tells the player once, when the hub first appears, that the save was
/// restored from the backup or could not be read at all.
class SigSaveRecoveryNotice extends ConsumerStatefulWidget {
  const SigSaveRecoveryNotice({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<SigSaveRecoveryNotice> createState() =>
      _SigSaveRecoveryNoticeState();
}

class _SigSaveRecoveryNoticeState extends ConsumerState<SigSaveRecoveryNotice> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _show());
  }

  void _show() {
    if (!mounted || ref.read(saveRecoveryNoticeShownProvider)) return;
    final source = ref.read(playerControllerProvider).value?.loadedFrom;
    final message = source == null ? null : saveRecoveryMessage(source);
    if (message == null) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    ref.read(saveRecoveryNoticeShownProvider.notifier).markShown();
    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        duration: SigMotion.saveNotice,
        // An action would make it persist; it must also leave by itself
        // (the app-wide messenger would carry it into a level).
        persist: false,
        action: SnackBarAction(label: 'OK', onPressed: () {}),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // The hub can appear before the save finishes loading.
    ref.listen(playerControllerProvider, (_, _) => _show());
    return widget.child;
  }
}
