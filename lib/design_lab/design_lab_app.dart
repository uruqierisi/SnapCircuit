import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/app_theme.dart';
import 'package:snap_circuit/app/theme/tokens/dimensions.dart';
import 'package:snap_circuit/design_lab/board/lab_scene.dart';
import 'package:snap_circuit/design_lab/concept.dart';
import 'package:snap_circuit/design_lab/lab_device_sheet.dart';
import 'package:snap_circuit/design_lab/lab_screen.dart';
import 'package:snap_circuit/design_lab/signature/sig_lab_body.dart';
import 'package:snap_circuit/game/levels/campaign.dart';

/// Playable design lab for the owner's review: every concept (A–C of Phase
/// 5.2 and D of Phase 5.3), both themes, any campaign level, real
/// rotations. Run with
/// `flutter run -t lib/design_lab/main.dart`. Not part of the shipped app.
class DesignLabApp extends StatefulWidget {
  const DesignLabApp({
    required this.campaign,
    this.signature = false,
    super.key,
  });

  final Campaign campaign;

  /// Opens on Concept D (the lab entry point does; tests start on A).
  final bool signature;

  @override
  State<DesignLabApp> createState() => _DesignLabAppState();
}

class _DesignLabAppState extends State<DesignLabApp> {
  ConceptId _concept = ConceptId.industrial;

  /// Concept D (Phase 5.3) is selected; it has its own renderer and UI.
  late bool _signature = widget.signature;
  final SigLabState _sig = SigLabState();
  bool _dark = false;
  bool _devices = false;
  int _level = 1;
  int _epoch = 0;

  int get _count => widget.campaign.levels.length;

  void _go(int level) => setState(() {
    _level = level.clamp(1, _count);
    _epoch++;
  });

  @override
  Widget build(BuildContext context) {
    final look = LabLook(_concept, dark: _dark);
    final level =
        widget.campaign.byNumber(_level) ?? widget.campaign.levels.first;
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'SNAP CIRCUIT design lab',
      theme: _dark ? AppTheme.dark() : AppTheme.light(),
      home: Scaffold(
        endDrawer: Drawer(child: SafeArea(child: _controls())),
        body: Builder(
          builder: (context) => Stack(
            children: [
              Positioned.fill(
                child: _signature
                    ? SigLabBody(
                        key: ValueKey(('sig', _level, _epoch)),
                        state: _sig,
                        campaign: widget.campaign,
                        level: level,
                        dark: _dark,
                        onNext: () => _go(_level + 1),
                      )
                    : _devices
                    ? LabDeviceSheet(look: look)
                    : LabScreen(
                        key: ValueKey(('lab', _level, _epoch)),
                        look: look,
                        scene: LabScene.start(level),
                        interactive: true,
                        onNext: () => _go(_level + 1),
                      ),
              ),
              Positioned(
                right: Space.xs,
                bottom: Space.xs,
                child: SafeArea(
                  child: IconButton.filledTonal(
                    tooltip: 'Design lab controls',
                    icon: const Icon(Icons.tune),
                    onPressed: () => Scaffold.of(context).openEndDrawer(),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _controls() => ListView(
    padding: const EdgeInsets.all(Space.lg),
    children: [
      Text('Concept', style: Theme.of(context).textTheme.titleMedium),
      Wrap(
        spacing: Space.sm,
        children: [
          for (final c in ConceptId.values)
            ChoiceChip(
              label: Text('${c.tag} · ${c.title}'),
              selected: !_signature && c == _concept,
              onSelected: (_) => setState(() {
                _concept = c;
                _signature = false;
              }),
            ),
          ChoiceChip(
            label: const Text('CONCEPT D · SNAP CIRCUIT Signature'),
            selected: _signature,
            onSelected: (_) => setState(() => _signature = true),
          ),
        ],
      ),
      SwitchListTile(
        title: const Text('Dark mode'),
        value: _dark,
        onChanged: (v) => setState(() => _dark = v),
      ),
      if (_signature)
        SigLabControls(
          state: _sig,
          campaign: widget.campaign,
          onChanged: () => setState(() => _epoch++),
        )
      else
        SwitchListTile(
          title: const Text('Device system sheet'),
          value: _devices,
          onChanged: (v) => setState(() => _devices = v),
        ),
      ListTile(
        title: Text('Level $_level of $_count'),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.remove),
              onPressed: () => _go(_level - 1),
            ),
            IconButton(
              icon: const Icon(Icons.add),
              onPressed: () => _go(_level + 1),
            ),
          ],
        ),
      ),
      Wrap(
        spacing: Space.sm,
        children: [
          for (final n in const [1, 8, 16, 20, 36, 50, 64, 75, 100])
            ActionChip(label: Text('L$n'), onPressed: () => _go(n)),
        ],
      ),
      ListTile(
        title: const Text('Restart level'),
        leading: const Icon(Icons.refresh),
        onTap: () => _go(_level),
      ),
    ],
  );
}
