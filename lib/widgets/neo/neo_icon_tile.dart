import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';
import '../../theme/neo_brutal_theme.dart';

/// Quadrado arredondado colorido com borda escura e sombra sólida para ícones.
class NeoIconTile extends StatelessWidget {
  final IconData icon;
  final Color backgroundColor;
  final Color? iconColor;
  final double size;
  final double iconSize;
  final double borderRadius;
  final VoidCallback? onTap;
  final String? semanticLabel;

  const NeoIconTile({
    super.key,
    required this.icon,
    required this.backgroundColor,
    this.iconColor,
    this.size = 40,
    this.iconSize = 20,
    this.borderRadius = 11,
    this.onTap,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    final resolvedIconColor = iconColor ??
        (backgroundColor.computeLuminance() > 0.45
            ? AppColors.onBrightInk
            : Colors.white);

    final tile = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: nb.border, width: 1.6),
        boxShadow: nb.pillShadow(),
      ),
      child: Icon(icon, color: resolvedIconColor, size: iconSize),
    );

    if (onTap == null) {
      if (semanticLabel != null) {
        return Semantics(
          label: semanticLabel,
          child: ExcludeSemantics(child: tile),
        );
      }
      return ExcludeSemantics(child: tile);
    }
    return Semantics(
      button: true,
      label: semanticLabel,
      onTap: onTap,
      child: ExcludeSemantics(
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(borderRadius),
            child: tile,
          ),
        ),
      ),
    );
  }
}
