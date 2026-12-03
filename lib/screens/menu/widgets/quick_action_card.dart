import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/economy/store_provider.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/neo_brutal_theme.dart';
import '../../../utils/loading_helper.dart';
import '../../../utils/snackbar_utils.dart';
import '../../../widgets/neo/neo_card.dart';
import '../../../widgets/neo/neo_icon_tile.dart';

/// Cartão compacto de atalho rápido no Hub (Missões, Loja, Ranking, Ajustes).
class QuickActionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final String route;
  final Color? accentColor;

  const QuickActionCard({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    required this.route,
    this.accentColor,
  });

  Color _resolveAccent() {
    if (accentColor != null) return accentColor!;
    switch (route) {
      case '/quests':
        return AppColors.accentMint;
      case '/store':
        return AppColors.accentPink;
      case '/ranking':
        return AppColors.accentGold;
      case '/settings':
        return AppColors.accentSky;
      default:
        return AppColors.accentPink;
    }
  }

  void _handleTap(BuildContext context) {
    if (route == '/store') {
      LoadingHelper.navigateWithPreload(
        context: context,
        routeName: '/store',
        fetchData: () async {
          final prov = context.read<StoreProvider>();
          if (prov.availableItems.isEmpty && prov.availableTitles.isEmpty) {
            await prov.loadAllData();
          }
        },
        extractImageUrls: () {
          final prov = context.read<StoreProvider>();
          return [
            ...prov.availableItems.map((e) => e.value),
            ...prov.purchasedItems.map((e) => e.value),
          ];
        },
      );
    } else if (route == '/ranking' ||
        route == '/quests' ||
        route == '/settings') {
      Navigator.pushNamed(context, route);
    } else {
      AppSnackBar.showInfo(context, 'Em breve: $title');
    }
  }

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    final accent = _resolveAccent();

    return NeoCard(
      onTap: () => _handleTap(context),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          NeoIconTile(
            icon: icon,
            backgroundColor: accent,
            size: 38,
            iconSize: 19,
          ),
          const SizedBox(height: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w900,
                  color: nb.ink,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                description,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: nb.mutedInk,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
