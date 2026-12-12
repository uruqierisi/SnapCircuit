import 'package:flutter/material.dart';

/// Asks before restarting an attempt with meaningful play, which counts as
/// a loss and costs a life (GDD §8). True means restart.
Future<bool> confirmRestart(BuildContext context) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Restart level?'),
      content: const Text('This attempt counts as a loss and costs 1 life.'),
      actions: [
        TextButton(
          key: const Key('restart.cancel'),
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Keep playing'),
        ),
        FilledButton(
          key: const Key('restart.confirm'),
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Restart'),
        ),
      ],
    ),
  );
  return ok ?? false;
}
