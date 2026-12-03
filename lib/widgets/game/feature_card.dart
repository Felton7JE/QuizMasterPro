import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';
import '../../theme/neo_brutal_theme.dart';
import '../neo/neo_card.dart';
import '../neo/neo_icon_tile.dart';

/// Cartão de destaque editorial utilizado na introdução e explicação de recursos.
class FeatureCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final Color? accentColor;

  const FeatureCard({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    final isSmall = MediaQuery.of(context).size.width < 600;
    final tileColor = accentColor ?? AppColors.accentGold;

    return NeoCard(
      padding: EdgeInsets.all(isSmall ? 18 : 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          NeoIconTile(
            icon: icon,
            backgroundColor: tileColor,
            size: isSmall ? 42 : 46,
            iconSize: isSmall ? 22 : 24,
          ),
          SizedBox(height: isSmall ? 14 : 18),
          Text(
            title,
            style: TextStyle(
              fontSize: isSmall ? 17 : 19,
              fontWeight: FontWeight.w900,
              color: nb.ink,
            ),
          ),
          SizedBox(height: isSmall ? 6 : 8),
          Text(
            description,
            style: TextStyle(
              fontSize: isSmall ? 13.5 : 15,
              color: nb.mutedInk,
              fontWeight: FontWeight.w600,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}
