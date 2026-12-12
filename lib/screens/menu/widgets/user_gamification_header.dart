import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/core/auth_provider.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/neo_brutal_theme.dart';
import '../../../widgets/economy/energy_recharge_modal.dart';
import '../../../widgets/neo/neo_pill.dart';

/// Faixa compacta de recursos do jogador (ofensiva, moedas, cristais, energia e nível).
class UserGamificationHeader extends StatelessWidget {
  const UserGamificationHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    return Consumer<AuthProvider>(
      builder: (context, authProvider, child) {
        final user = authProvider.currentUser;
        if (user == null) return const SizedBox.shrink();

        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              NeoPill(
                label: '${user.currentStreak}d',
                semanticLabel: 'Ofensiva: ${user.currentStreak} dias',
                icon: Icons.local_fire_department_rounded,
                backgroundColor: nb.pillGold,
                iconColor: AppColors.accentGold,
                tabularNumbers: true,
              ),
              const SizedBox(width: 8),
              NeoPill(
                label: '${user.coins}',
                semanticLabel: '${user.coins} moedas',
                icon: Icons.monetization_on_rounded,
                backgroundColor: nb.surface,
                iconColor: AppColors.accentGold,
                tabularNumbers: true,
              ),
              const SizedBox(width: 8),
              NeoPill(
                label: '${user.crystals}',
                semanticLabel: '${user.crystals} cristais, abrir loja',
                icon: Icons.diamond_rounded,
                backgroundColor: nb.pillPink,
                iconColor: AppColors.accentPink,
                tabularNumbers: true,
                onTap: () => Navigator.pushNamed(context, '/store'),
              ),
              const SizedBox(width: 8),
              NeoPill(
                label: '${user.energy} +',
                semanticLabel: '${user.energy} de energia, recarregar',
                icon: Icons.bolt_rounded,
                backgroundColor: nb.pillBlue,
                iconColor: AppColors.accentSky,
                tabularNumbers: true,
                onTap: () => EnergyRechargeModal.show(context),
              ),
              const SizedBox(width: 8),
              NeoPill(
                label: 'Nv. ${user.level}',
                semanticLabel: 'Nível ${user.level}',
                icon: Icons.star_rounded,
                backgroundColor: nb.pillGreen,
                iconColor: AppColors.accentMint,
                tabularNumbers: true,
              ),
            ],
          ),
        );
      },
    );
  }
}
