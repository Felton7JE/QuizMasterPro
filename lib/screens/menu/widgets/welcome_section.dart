import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/core/auth_provider.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/neo_brutal_theme.dart';
import '../../../utils/format_utils.dart';
import '../../../widgets/neo/neo_button.dart';
import '../../../widgets/neo/neo_card.dart';
import '../../../widgets/neo/neo_icon_tile.dart';
import '../../../widgets/neo/neo_stat_row.dart';

/// Card herói editorial do Hub Inicial com ação principal e métricas em linha.
class WelcomeSection extends StatelessWidget {
  const WelcomeSection({super.key});

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    return Consumer<AuthProvider>(
      builder: (context, authProvider, child) {
        final user = authProvider.currentUser;
        final displayName = FormatUtils.formatPublicUsername(
          user?.fullName ?? user?.username,
          fallback: 'Jogador',
        );
        final winRate = user?.gamesPlayed != null && user!.gamesPlayed > 0
            ? ((user.gamesWon / user.gamesPlayed) * 100).toStringAsFixed(0)
            : '0';

        return Column(
          children: [
            NeoCard(
              backgroundColor: nb.heroBg,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const NeoIconTile(
                        icon: Icons.map_rounded,
                        backgroundColor: AppColors.accentGold,
                        size: 48,
                        iconSize: 24,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'ARENA PRINCIPAL',
                              style: TextStyle(
                                color: nb.mutedInk,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.7,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Olá, $displayName',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: nb.ink,
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -0.3,
                              ),
                            ),
                            Text(
                              'Avance na jornada solo ou entre numa partida',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: nb.mutedInk,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  NeoButton(
                    fullWidth: true,
                    height: 46,
                    variant: NeoButtonVariant.primary,
                    label: 'CONTINUAR JORNADA →',
                    onPressed: () => Navigator.pushNamed(context, '/solo-map'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            NeoStatRow(
              items: [
                NeoStatItem(
                  value: '${user?.gamesWon ?? 0}',
                  label: 'Vitórias',
                  valueColor: AppColors.accentMint,
                ),
                NeoStatItem(
                  value: '$winRate%',
                  label: 'Taxa Vitória',
                  valueColor: AppColors.accentPinkSoft,
                ),
                NeoStatItem(
                  value: '${user?.bestStreak ?? 0}x',
                  label: 'Melhor Combo',
                  valueColor: AppColors.accentGold,
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}
