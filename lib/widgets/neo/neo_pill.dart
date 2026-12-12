import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../theme/neo_brutal_theme.dart';

/// Pílula compacta com borda definida e sombra dura para status, moedas e tags.
class NeoPill extends StatelessWidget {
  final String label;
  final IconData? icon;
  final Color? backgroundColor;
  final Color? textColor;
  final Color? iconColor;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final double fontSize;
  final bool tabularNumbers;
  final String? semanticLabel;

  const NeoPill({
    super.key,
    required this.label,
    this.icon,
    this.backgroundColor,
    this.textColor,
    this.iconColor,
    this.onTap,
    this.padding = const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    this.fontSize = 12,
    this.tabularNumbers = false,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    final fg = textColor ?? nb.ink;
    final pill = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: backgroundColor ?? nb.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: nb.border, width: 1.6),
        boxShadow: nb.pillShadow(),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: fontSize + 2, color: iconColor ?? fg),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: fg,
                fontSize: fontSize,
                fontWeight: FontWeight.w800,
                fontFeatures: tabularNumbers
                    ? const [FontFeature.tabularFigures()]
                    : null,
              ),
            ),
          ),
        ],
      ),
    );

    final content = onTap == null
        ? pill
        : GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              onTap?.call();
            },
            child: pill,
          );

    return Semantics(
      button: onTap != null,
      label: semanticLabel ?? label,
      onTap: onTap,
      child: ExcludeSemantics(child: content),
    );
  }
}
