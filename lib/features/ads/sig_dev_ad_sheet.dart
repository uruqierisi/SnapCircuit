import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/features/ads/ad_providers.dart';
import 'package:snap_circuit/features/daily/sig_daily_sheet.dart';
import 'package:snap_circuit/services/ads/ad_service.dart';
import 'package:snap_circuit/services/ads/dev_ad_service.dart';
import 'package:snap_circuit/shared/signature/sig_button.dart';

/// Presents the development stand-in for an ad on the root navigator.
/// Debug builds only, and only with `SNAP_DEV_ADS` (see `adServiceFor`).
Future<DevAdOutcome> presentDevAd(AdKind kind) async {
  final context = rootNavigatorKey.currentContext;
  if (context == null) return DevAdOutcome.interrupted;
  final p = SignaturePalette.forBrightness(Theme.of(context).brightness);
  final outcome = await showModalBottomSheet<DevAdOutcome>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: p.scrim,
    builder: (sheet) => SigDevAdSheet(
      palette: p,
      kind: kind,
      onDone: (o) => Navigator.of(sheet).pop(o),
    ),
  );
  return outcome ?? DevAdOutcome.cancelled;
}

/// A plainly labelled test sheet standing in for an advertisement. It is
/// not an ad, shows no third-party content and earns nothing. Leaving
/// the app while it is open counts as an interruption (no reward).
class SigDevAdSheet extends StatefulWidget {
  const SigDevAdSheet({
    required this.palette,
    required this.kind,
    required this.onDone,
    super.key,
  });

  final SignaturePalette palette;
  final AdKind kind;
  final ValueChanged<DevAdOutcome> onDone;

  @override
  State<SigDevAdSheet> createState() => _SigDevAdSheetState();
}

class _SigDevAdSheetState extends State<SigDevAdSheet> {
  late final AppLifecycleListener _lifecycle;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onHide: () => _finish(DevAdOutcome.interrupted),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _finish(DevAdOutcome outcome) {
    if (_done) return;
    _done = true;
    widget.onDone(outcome);
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final rewarded = widget.kind == AdKind.rewarded;
    return SigSheetFrame(
      palette: p,
      children: [
        Text(
          'DEVELOPMENT TEST AD',
          textAlign: TextAlign.center,
          style: SigType.headline.copyWith(color: p.text, fontSize: 24),
        ),
        const SizedBox(height: 6),
        Text(
          'Not a real advertisement. Debug builds only.',
          textAlign: TextAlign.center,
          style: SigType.body.copyWith(color: p.textMuted),
        ),
        const SizedBox(height: 6),
        Text(
          rewarded ? 'REWARDED' : 'INTERSTITIAL',
          textAlign: TextAlign.center,
          style: SigType.label.copyWith(color: p.accent),
        ),
        const SizedBox(height: 18),
        SigButton(
          palette: p,
          label: rewarded ? 'FINISH VIEW' : 'CONTINUE',
          colour: p.success,
          onPressed: () => _finish(DevAdOutcome.completed),
        ),
        const SizedBox(height: 10),
        SigButton.secondary(
          palette: p,
          label: 'CLOSE EARLY',
          onPressed: () => _finish(DevAdOutcome.cancelled),
        ),
      ],
    );
  }
}
