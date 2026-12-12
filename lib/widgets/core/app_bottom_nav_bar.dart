import 'package:flutter/material.dart';
import '../../theme/neo_brutal_theme.dart';

/// Barra de navegação inferior persistente em todas as telas fora de partida/sala.
///
/// [activeIndex]:
/// - `0`: Início (`/menu`)
/// - `1`: Ranking (`/ranking`)
/// - `2`: Loja (`/store`)
/// - `3`: Missões (`/quests`)
/// - `-1`: Outras telas de navegação (Perfil, Configurações, Modos, Mapas, Estudo, Social)
class AppBottomNavBar extends StatelessWidget {
  final int activeIndex;
  final VoidCallback? onOpenStore;
  final ValueChanged<int>? onIndexChanged;

  /// Callback usado pelos ecrãs que controlam a navegação através de tabs.
  final ValueChanged<int>? onTabTap;

  const AppBottomNavBar({
    super.key,
    this.activeIndex = -1,
    this.onOpenStore,
    this.onIndexChanged,
    this.onTabTap,
  });

  void _navigateTo(BuildContext context, int targetIndex, String route) {
    if (targetIndex == activeIndex) return;
    final onTabChanged = onTabTap ?? onIndexChanged;
    if (onTabChanged != null) {
      onTabChanged(targetIndex);
      return;
    }

    if (targetIndex == 0) {
      Navigator.pushNamedAndRemoveUntil(context, '/menu', (r) => false);
      return;
    }

    if (targetIndex == 2 && onOpenStore != null) {
      onOpenStore!();
      return;
    }

    if (activeIndex == 0) {
      Navigator.pushNamed(context, route);
    } else {
      Navigator.pushReplacementNamed(context, route);
    }
  }

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    return Container(
      decoration: BoxDecoration(
        color: nb.surface,
        border: Border(top: BorderSide(color: nb.border, width: 2)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: [
              _BottomNavItem(
                icon: Icons.home_rounded,
                label: 'Início',
                isActive: activeIndex == 0,
                onTap: () => _navigateTo(context, 0, '/menu'),
              ),
              _BottomNavItem(
                icon: Icons.leaderboard_rounded,
                label: 'Ranking',
                isActive: activeIndex == 1,
                onTap: () => _navigateTo(context, 1, '/ranking'),
              ),
              _BottomNavItem(
                icon: Icons.storefront_rounded,
                label: 'Loja',
                isActive: activeIndex == 2,
                onTap: () => _navigateTo(context, 2, '/store'),
              ),
              _BottomNavItem(
                icon: Icons.assignment_turned_in_rounded,
                label: 'Missões',
                isActive: activeIndex == 3,
                onTap: () => _navigateTo(context, 3, '/quests'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BottomNavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _BottomNavItem({
    required this.icon,
    required this.label,
    this.isActive = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    return Expanded(
      child: Semantics(
        button: true,
        selected: isActive,
        label: label,
        onTap: onTap,
        child: ExcludeSemantics(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 3),
              padding: const EdgeInsets.symmetric(vertical: 6),
              decoration: isActive
                  ? BoxDecoration(
                      color: nb.pillPink,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: nb.border, width: 1.5),
                      boxShadow: nb.pillShadow(),
                    )
                  : null,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    icon,
                    size: 20,
                    color: isActive ? nb.ink : nb.mutedInk,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: isActive ? FontWeight.w900 : FontWeight.w700,
                      color: isActive ? nb.ink : nb.mutedInk,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
