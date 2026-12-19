import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/app/theme/system_bars.dart';
import 'package:snap_circuit/features/connectivity/connection_lost_painter.dart';
import 'package:snap_circuit/features/connectivity/connectivity_controller.dart';
import 'package:snap_circuit/game/connectivity/connection_monitor.dart';
import 'package:snap_circuit/shared/signature/sig_button.dart';

/// The connection-required overlay (D-067). It covers the screen and
/// takes every touch, watches connectivity while open (automatic checks
/// with back-off), and enables CONTINUE as soon as the internet answers.
/// RECONNECT checks at once. [leaveLabel] offers a way out (HOME, CLOSE)
/// that never costs the player anything.
class SigConnectionOverlay extends ConsumerStatefulWidget {
  const SigConnectionOverlay({
    required this.palette,
    required this.still,
    required this.leaveLabel,
    required this.onExit,
    super.key,
  });

  final SignaturePalette palette;
  final bool still;
  final String leaveLabel;

  /// True for CONTINUE (online), false for leaving.
  final ValueChanged<bool> onExit;

  @override
  ConsumerState<SigConnectionOverlay> createState() =>
      _SigConnectionOverlayState();
}

class _SigConnectionOverlayState extends ConsumerState<SigConnectionOverlay>
    with SingleTickerProviderStateMixin {
  late final ConnectivityController _connectivity;
  late final Ticker _ticker;
  final ValueNotifier<double> _time = ValueNotifier(0);
  bool _checking = false;
  bool _stillOffline = false;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _connectivity = ref.read(connectivityControllerProvider.notifier)..watch();
    _ticker = createTicker((e) => _time.value = e.inMicroseconds / 1e6);
    if (!widget.still) unawaited(_ticker.start());
  }

  @override
  void dispose() {
    _connectivity.unwatch();
    _ticker.dispose();
    _time.dispose();
    super.dispose();
  }

  Future<void> _reconnect() async {
    setState(() {
      _checking = true;
      _stillOffline = false;
    });
    final ok = await _connectivity.check();
    if (!mounted) return;
    setState(() {
      _checking = false;
      _stillOffline = !ok;
    });
  }

  void _exit(bool resumed) {
    if (_done) return;
    _done = true;
    widget.onExit(resumed);
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final status = ref.watch(connectivityControllerProvider).status;
    final online = status == ConnectionStatus.online;
    final (line, colour) = switch ((online, _checking, _stillOffline)) {
      (true, _, _) => ('CONNECTED', p.success),
      (_, true, _) => ('CHECKING CONNECTION…', p.accent),
      (_, _, true) => ('STILL OFFLINE · CHECK WI-FI OR MOBILE DATA', p.danger),
      _ => ('NO INTERNET · RETRYING AUTOMATICALLY', p.textMuted),
    };
    return PopScope(
      canPop: false,
      child: SigSystemBarsRegion(
        dark: true,
        child: Material(
          type: MaterialType.transparency,
          child: ColoredBox(
            color: p.scrim,
            child: SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(20, 22, 20, 16),
                      decoration: BoxDecoration(
                        color: p.surface,
                        borderRadius: BorderRadius.circular(SigRadii.panel),
                        border: Border.all(color: p.danger, width: 2),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'CONNECTION LOST',
                            textAlign: TextAlign.center,
                            style: SigType.headline.copyWith(color: p.text),
                          ),
                          const SizedBox(height: 12),
                          ExcludeSemantics(
                            child: AspectRatio(
                              aspectRatio: 2.2,
                              child: ValueListenableBuilder<double>(
                                valueListenable: _time,
                                builder: (_, t, _) => CustomPaint(
                                  painter: ConnectionLostPainter(
                                    palette: p,
                                    time: t,
                                    still: widget.still,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Internet connection required.',
                            textAlign: TextAlign.center,
                            style: SigType.body.copyWith(
                              color: p.text,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Connect to Wi-Fi or mobile data to continue playing.',
                            textAlign: TextAlign.center,
                            style: SigType.body.copyWith(color: p.textMuted),
                          ),
                          const SizedBox(height: 12),
                          Semantics(
                            liveRegion: true,
                            child: Text(
                              line,
                              textAlign: TextAlign.center,
                              style: SigType.label.copyWith(color: colour),
                            ),
                          ),
                          const SizedBox(height: 14),
                          SigButton(
                            palette: p,
                            label: online
                                ? 'CONTINUE'
                                : _checking
                                ? 'CHECKING…'
                                : 'RECONNECT',
                            colour: online ? p.success : p.accent,
                            onPressed: online
                                ? () => _exit(true)
                                : _checking
                                ? null
                                : () => unawaited(_reconnect()),
                          ),
                          const SizedBox(height: 8),
                          SigButton.secondary(
                            palette: p,
                            label: widget.leaveLabel,
                            onPressed: () => _exit(false),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
