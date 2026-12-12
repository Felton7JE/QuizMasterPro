import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';
import '../../theme/neo_brutal_theme.dart';
import '../neo/neo_card.dart';
import '../neo/neo_icon_tile.dart';

/// Cartão de modo de jogo com estética Neo-Brutalista (substitui blocos arco-íris).
class CategoryCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final List<Color> gradient;
  final VoidCallback onTap;

  const CategoryCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.gradient,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    final accent = gradient.isNotEmpty ? gradient.first : AppColors.accentPink;

    return NeoCard(
      onTap: onTap,
      semanticLabel: '$title. $subtitle',
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          NeoIconTile(
            icon: icon,
            backgroundColor: accent,
            size: 52,
            iconSize: 26,
            borderRadius: 14,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: nb.ink,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: nb.mutedInk,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: nb.surfaceAlt,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: nb.border, width: 1.5),
            ),
            child: Icon(
              Icons.arrow_forward_rounded,
              color: nb.ink,
              size: 18,
            ),
          ),
        ],
      ),
    );
  }
}
