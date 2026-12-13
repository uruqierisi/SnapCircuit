import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snap_circuit/features/purchases/purchase_flow.dart';

bool _delivered = false;

/// Delivers paid but unfinished purchases once per app session, when the
/// hub first appears (Phase 12, D-066): pending payments that cleared
/// while the app was closed, or a delivery a crash interrupted.
class SigUnfinishedPurchases extends ConsumerStatefulWidget {
  const SigUnfinishedPurchases({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<SigUnfinishedPurchases> createState() =>
      _SigUnfinishedPurchasesState();
}

class _SigUnfinishedPurchasesState
    extends ConsumerState<SigUnfinishedPurchases> {
  @override
  void initState() {
    super.initState();
    if (_delivered) return;
    _delivered = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(deliverUnfinished(ref));
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
