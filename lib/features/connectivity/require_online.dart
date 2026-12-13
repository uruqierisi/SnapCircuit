import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snap_circuit/app/shell/sig_navigation.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/features/connectivity/connectivity_controller.dart';
import 'package:snap_circuit/features/connectivity/sig_connection_overlay.dart';
import 'package:snap_circuit/features/settings/preferences_controller.dart';

bool _overlayOpen = false;

/// Whether the connection overlay is on screen (never stacked).
bool get connectionOverlayOpen => _overlayOpen;

/// Gate for gameplay (D-067): true at once after a recent successful
/// check, otherwise checks now. Offline, it shows the connection overlay
/// and returns whether the player continued once back online (false:
/// they left, or the overlay was already open elsewhere).
Future<bool> requireOnline(
  BuildContext context,
  WidgetRef ref, {
  String leaveLabel = 'HOME',
}) async {
  final connectivity = ref.read(connectivityControllerProvider.notifier);
  if (connectivity.isFresh || await connectivity.check()) return true;
  if (!context.mounted) return false;
  return showConnectionOverlay(context, ref, leaveLabel: leaveLabel);
}

/// Shows the connection overlay unless one is already open. Returns
/// true when the player continued online.
Future<bool> showConnectionOverlay(
  BuildContext context,
  WidgetRef ref, {
  required String leaveLabel,
}) async {
  if (_overlayOpen) return false;
  _overlayOpen = true;
  try {
    final palette = SigNavigation.paletteOf(context);
    final still =
        ref.read(preferencesControllerProvider).reducedMotion ||
        MediaQuery.disableAnimationsOf(context);
    final resumed = await showGeneralDialog<bool>(
      context: context,
      barrierColor: Colors.transparent,
      transitionDuration: still ? Duration.zero : SigMotion.panelIn,
      transitionBuilder: (_, animation, _, child) =>
          FadeTransition(opacity: animation, child: child),
      pageBuilder: (dialog, _, _) => SigConnectionOverlay(
        palette: palette,
        still: still,
        leaveLabel: leaveLabel,
        onExit: (r) => Navigator.of(dialog).pop(r),
      ),
    );
    return resumed ?? false;
  } finally {
    _overlayOpen = false;
  }
}

/// Checks the connection once when the hub first appears (app start)
/// and shows the overlay if the game is offline. The hub stays usable
/// behind CLOSE; levels are gated again when they start.
class SigConnectionStartupCheck extends ConsumerStatefulWidget {
  const SigConnectionStartupCheck({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<SigConnectionStartupCheck> createState() =>
      _SigConnectionStartupCheckState();
}

bool _startupChecked = false;

class _SigConnectionStartupCheckState
    extends ConsumerState<SigConnectionStartupCheck> {
  @override
  void initState() {
    super.initState();
    if (_startupChecked) return;
    _startupChecked = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(requireOnline(context, ref, leaveLabel: 'CLOSE'));
      }
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Lets tests run the startup check again.
@visibleForTesting
void resetConnectionStartupCheck() => _startupChecked = false;
