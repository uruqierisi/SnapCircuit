import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/features/ads/ad_providers.dart';
import 'package:snap_circuit/features/daily/sig_daily_sheet.dart';
import 'package:snap_circuit/services/purchases/dev_purchase_service.dart';
import 'package:snap_circuit/services/purchases/purchase_service.dart';
import 'package:snap_circuit/shared/signature/sig_button.dart';

/// Presents the test-store sheet on the root navigator. Debug builds
/// only, and only with `SNAP_DEV_IAP` (see `purchasesFor`).
Future<DevPurchaseChoice> presentDevPurchase(StoreProduct product) async {
  final context = rootNavigatorKey.currentContext;
  if (context == null) return DevPurchaseChoice.cancel;
  final p = SignaturePalette.forBrightness(Theme.of(context).brightness);
  final choice = await showModalBottomSheet<DevPurchaseChoice>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: p.scrim,
    builder: (sheet) => SigDevPurchaseSheet(
      palette: p,
      product: product,
      onDone: (c) => Navigator.of(sheet).pop(c),
    ),
  );
  return choice ?? DevPurchaseChoice.cancel;
}

/// A plainly labelled stand-in for the platform purchase sheet. No money
/// moves and nothing reaches a store.
class SigDevPurchaseSheet extends StatelessWidget {
  const SigDevPurchaseSheet({
    required this.palette,
    required this.product,
    required this.onDone,
    super.key,
  });

  final SignaturePalette palette;
  final StoreProduct product;
  final ValueChanged<DevPurchaseChoice> onDone;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return SigSheetFrame(
      palette: p,
      children: [
        Text(
          'DEVELOPMENT TEST PURCHASE',
          textAlign: TextAlign.center,
          style: SigType.headline.copyWith(color: p.text, fontSize: 22),
        ),
        const SizedBox(height: 6),
        Text(
          'No money moves. Debug builds only.',
          textAlign: TextAlign.center,
          style: SigType.body.copyWith(color: p.textMuted),
        ),
        const SizedBox(height: 6),
        Text(
          '${product.title} · ${product.price}',
          textAlign: TextAlign.center,
          style: SigType.label.copyWith(color: p.accent),
        ),
        const SizedBox(height: 16),
        SigButton(
          palette: p,
          label: 'COMPLETE TEST PAYMENT',
          colour: p.success,
          onPressed: () => onDone(DevPurchaseChoice.pay),
        ),
        const SizedBox(height: 8),
        SigButton.secondary(
          palette: p,
          label: 'LEAVE PENDING',
          onPressed: () => onDone(DevPurchaseChoice.pending),
        ),
        const SizedBox(height: 8),
        SigButton.secondary(
          palette: p,
          label: 'SIMULATE FAILURE',
          onPressed: () => onDone(DevPurchaseChoice.fail),
        ),
        const SizedBox(height: 8),
        SigButton.secondary(
          palette: p,
          label: 'CANCEL',
          onPressed: () => onDone(DevPurchaseChoice.cancel),
        ),
      ],
    );
  }
}
