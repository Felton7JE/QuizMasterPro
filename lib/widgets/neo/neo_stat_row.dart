import 'package:flutter/material.dart';
import '../../theme/neo_brutal_theme.dart';
import 'neo_card.dart';

/// Item individual de métrica no [NeoStatRow].
class NeoStatItem {
  final String value;
  final String label;
  final Color? valueColor;
  final IconData? icon;
  final Color? accentColor;

  const NeoStatItem({
    required this.value,
    required this.label,
    this.valueColor,
    this.icon,
    this.accentColor,
  });
}

/// Bloco compacto de métricas lado a lado em linha única (substitui caixas empilhadas).
class NeoStatRow extends StatelessWidget {
  final List<NeoStatItem> items;
  final Color? backgroundColor;

  const NeoStatRow({
    super.key,
    required this.items,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    return NeoCard(
      backgroundColor: backgroundColor,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      child: Row(
        children: [
          for (int i = 0; i < items.length; i++) ...[
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (items[i].icon != null) ...[
                        Container(
                          width: 22,
                          height: 22,
                          decoration: BoxDecoration(
                            color: items[i].accentColor ?? nb.surfaceAlt,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: nb.border, width: 1.5),
                          ),
                          child: Icon(
                            items[i].icon,
                            size: 13,
                            color: items[i].accentColor != null
                                ? const Color(0xFF141418)
                                : nb.ink,
                          ),
                        ),
                        const SizedBox(width: 6),
                      ],
                      Flexible(
                        child: Text(
                          items[i].value,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: items[i].valueColor ?? nb.ink,
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    items[i].label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: nb.mutedInk,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            if (i < items.length - 1)
              Container(
                width: 1.5,
                height: 28,
                color: nb.divider,
              ),
          ],
        ],
      ),
    );
  }
}
