import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../theme/app_colors.dart';
import '../../theme/neo_brutal_theme.dart';

/// Item individual do [NeoSegmentedControl].
class NeoSegmentItem<T> {
  final T value;
  final String label;
  final IconData? icon;

  const NeoSegmentItem({
    required this.value,
    required this.label,
    this.icon,
  });
}

/// Seletor segmentado estilo caixa de abas física para filtros e modos.
class NeoSegmentedControl<T> extends StatelessWidget {
  final List<NeoSegmentItem<T>> items;
  final T selectedValue;
  final ValueChanged<T> onChanged;
  final Color activeColor;

  const NeoSegmentedControl({
    super.key,
    required this.items,
    required this.selectedValue,
    required this.onChanged,
    this.activeColor = AppColors.accentPink,
  });

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    final activeFg = activeColor.computeLuminance() > 0.45
        ? AppColors.onBrightInk
        : Colors.white;

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: nb.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: nb.border, width: 1.8),
        boxShadow: nb.pillShadow(),
      ),
      child: Row(
        children: items.map((item) {
          final isSelected = item.value == selectedValue;
          return Expanded(
            child: Semantics(
              button: true,
              selected: isSelected,
              label: item.label,
              onTap: isSelected
                  ? null
                  : () {
                      HapticFeedback.selectionClick();
                      onChanged(item.value);
                    },
              child: ExcludeSemantics(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    if (!isSelected) {
                      HapticFeedback.selectionClick();
                      onChanged(item.value);
                    }
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 140),
                    curve: Curves.easeOut,
                    padding:
                        const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
                    decoration: BoxDecoration(
                      color: isSelected ? activeColor : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                      border: isSelected
                          ? Border.all(color: nb.border, width: 1.5)
                          : null,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (item.icon != null) ...[
                          Icon(
                            item.icon,
                            size: 15,
                            color: isSelected ? activeFg : nb.mutedInk,
                          ),
                          const SizedBox(width: 4),
                        ],
                        Flexible(
                          child: Text(
                            item.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: isSelected
                                  ? FontWeight.w900
                                  : FontWeight.w700,
                              color: isSelected ? activeFg : nb.mutedInk,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
