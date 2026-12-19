import 'package:flutter/material.dart';
import 'package:snap_circuit/app/theme/concepts/signature_palette.dart';
import 'package:snap_circuit/app/theme/concepts/signature_tokens.dart';
import 'package:snap_circuit/features/cosmetics/sig_cosmetic_preview.dart';
import 'package:snap_circuit/game/cosmetics/cosmetic_catalog.dart';
import 'package:snap_circuit/shared/signature/sig_pressable.dart';

/// The Store's entry to the Looks shop: three live previews fanned like
/// cards over a deep tray, with the shop's name and size.
class SigLooksBanner extends StatelessWidget {
  const SigLooksBanner({required this.palette, required this.onTap, super.key});

  final SignaturePalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final fan = [
      CosmeticCatalog.boards[3],
      CosmeticCatalog.worlds[0],
      CosmeticCatalog.palettes[0],
    ];
    return Semantics(
      container: true,
      button: true,
      label: 'Looks shop, ${CosmeticCatalog.all.length} styles for coins',
      excludeSemantics: true,
      child: SigPressable(
        onTap: onTap,
        child: Container(
          // Grows with large text sizes instead of clipping its title.
          constraints: const BoxConstraints(minHeight: 132),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [p.tray, p.trayRim],
            ),
            borderRadius: BorderRadius.circular(SigRadii.panel),
            boxShadow: [
              BoxShadow(
                color: p.shadow,
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'LOOKS',
                      style: SigType.headline.copyWith(color: p.textOnTray),
                    ),
                    Text(
                      'Boards, energy, frames, victory styles and world '
                      'skins · ${CosmeticCatalog.all.length} styles',
                      style: SigType.label.copyWith(color: p.textOnTray),
                    ),
                  ],
                ),
              ),
              SizedBox(
                width: 132,
                height: 108,
                child: Stack(
                  children: [
                    for (final (i, item) in fan.indexed)
                      Positioned(
                        left: i * 30.0,
                        top: 6 + (i == 1 ? 0 : 8),
                        child: Transform.rotate(
                          angle: (i - 1) * 0.14,
                          child: Container(
                            width: 70,
                            height: 88,
                            decoration: BoxDecoration(
                              color: p.surface,
                              borderRadius: BorderRadius.circular(
                                SigRadii.chip,
                              ),
                              boxShadow: [
                                BoxShadow(color: p.shadow, blurRadius: 8),
                              ],
                            ),
                            padding: const EdgeInsets.all(4),
                            child: SigCosmeticPreview(
                              palette: p,
                              item: item,
                              t: 0.6,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
