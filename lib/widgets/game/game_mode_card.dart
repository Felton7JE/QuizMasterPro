import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';
import '../../theme/neo_brutal_theme.dart';
import '../neo/neo_widgets.dart';

class GameModeCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final String players;
  final String duration;
  final String categories;
  final String? badge;
  final VoidCallback onTap;

  const GameModeCard({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    required this.players,
    required this.duration,
    required this.categories,
    this.badge,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 600;

    return NeoCard(
      padding: EdgeInsets.all(isSmallScreen ? 16 : 20),
      backgroundColor: nb.surface,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              NeoIconTile(
                icon: icon,
                backgroundColor: AppColors.accentPink,
                iconColor: Colors.white,
                size: isSmallScreen ? 40 : 44,
                iconSize: isSmallScreen ? 20 : 22,
              ),
              const Spacer(),
              if (badge != null)
                NeoPill(
                  label: badge!,
                  backgroundColor: badge == 'Popular'
                      ? AppColors.accentGold
                      : badge == 'Novo'
                          ? AppColors.accentMint
                          : AppColors.error,
                  textColor: (badge == 'Popular' || badge == 'Novo')
                      ? AppColors.onBrightInk
                      : Colors.white,
                  fontSize: isSmallScreen ? 10 : 11,
                ),
            ],
          ),
          SizedBox(height: isSmallScreen ? 12 : 16),
          Text(
            title,
            style: TextStyle(
              fontSize: isSmallScreen ? 16 : 18,
              fontWeight: FontWeight.w900,
              color: nb.ink,
            ),
          ),
          SizedBox(height: isSmallScreen ? 6 : 8),
          Text(
            description,
            style: TextStyle(
              fontSize: isSmallScreen ? 12.5 : 14,
              color: nb.mutedInk,
              fontWeight: FontWeight.w600,
              height: 1.4,
            ),
            maxLines: isSmallScreen ? 2 : 3,
            overflow: TextOverflow.ellipsis,
          ),
          SizedBox(height: isSmallScreen ? 12 : 16),
          _buildModeStats(context, players, duration, categories, isSmallScreen),
          SizedBox(height: isSmallScreen ? 12 : 16),
          NeoButton(
            label: isSmallScreen ? 'Jogar' : 'Criar Sala',
            variant: NeoButtonVariant.primary,
            fullWidth: true,
            height: 44,
            onPressed: onTap,
          ),
        ],
      ),
    );
  }

  Widget _buildModeStats(
    BuildContext context,
    String players,
    String duration,
    String categories,
    bool isSmallScreen,
  ) {
    return Column(
      children: [
        _buildStatRow(context, Icons.group_rounded, players, isSmallScreen),
        SizedBox(height: isSmallScreen ? 3 : 5),
        _buildStatRow(context, Icons.timer_rounded, duration, isSmallScreen),
        SizedBox(height: isSmallScreen ? 3 : 5),
        _buildStatRow(context, Icons.category_rounded, categories, isSmallScreen),
      ],
    );
  }

  Widget _buildStatRow(
    BuildContext context,
    IconData icon,
    String text,
    bool isSmallScreen,
  ) {
    final nb = context.nb;
    return Row(
      children: [
        Icon(icon, size: isSmallScreen ? 13 : 15, color: nb.mutedInk),
        SizedBox(width: isSmallScreen ? 6 : 8),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: isSmallScreen ? 11.5 : 12.5,
              color: nb.mutedInk,
              fontWeight: FontWeight.w700,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
