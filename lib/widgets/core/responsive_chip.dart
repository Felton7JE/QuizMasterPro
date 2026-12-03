import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';
import '../../theme/neo_brutal_theme.dart';
import '../neo/neo_pill.dart';

/// Chip selecionável no estilo Neo-Brutalista para filtros e configurações.
class ResponsiveChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final bool showCheckmark;

  const ResponsiveChip({
    super.key,
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.showCheckmark = false,
  });

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    return NeoPill(
      label: showCheckmark && isSelected ? '$label ✓' : label,
      icon: icon,
      onTap: onTap,
      backgroundColor: isSelected ? AppColors.accentPink : nb.surface,
      textColor: isSelected ? Colors.white : nb.ink,
      iconColor: isSelected ? Colors.white : nb.mutedInk,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      fontSize: 12.5,
    );
  }
}
