import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';
import '../../theme/neo_brutal_theme.dart';
//import '../../widgets/core/app_bottom_nav_bar.dart';
import '../../widgets/neo/neo_widgets.dart';
import '../solo/solo_setup_screen.dart';

class FreeModeMenuScreen extends StatelessWidget {
  const FreeModeMenuScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    return NeoScaffold(
      //bottomNavigationBar: const AppBottomNavBar(),
      appBar: const NeoAppBar(title: 'Modo Livre'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Escolha seu desafio',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: nb.ink,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Treine categorias, teste resistência ou corra contra o relógio.',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: nb.mutedInk,
              ),
            ),
            const SizedBox(height: 20),
            _buildModeCard(
              context,
              nb: nb,
              title: 'Treino Clássico',
              description: 'Escolha a categoria e jogue no seu próprio ritmo.',
              icon: Icons.school_rounded,
              color: AppColors.accentSky,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const SoloSetupScreen()),
                );
              },
            ),
            const SizedBox(height: 14),
            _buildModeCard(
              context,
              nb: nb,
              title: 'Sobrevivência',
              description: '3 vidas. Perguntas infinitas. Até onde você vai?',
              icon: Icons.favorite_rounded,
              color: AppColors.accentPink,
              onTap: () {
                Navigator.pushNamed(context, '/quiz-countdown', arguments: {
                  'gameMode': 'SURVIVAL',
                });
              },
            ),
            const SizedBox(height: 14),
            _buildModeCard(
              context,
              nb: nb,
              title: 'Contra o Tempo',
              description:
                  '60 segundos. Responda rápido para ganhar segundos extras!',
              icon: Icons.timer_rounded,
              color: AppColors.accentGold,
              onTap: () {
                Navigator.pushNamed(context, '/quiz-countdown', arguments: {
                  'gameMode': 'TIME_ATTACK',
                });
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildModeCard(
    BuildContext context, {
    required NeoBrutalTheme nb,
    required String title,
    required String description,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return NeoCard(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          NeoIconTile(
            icon: icon,
            backgroundColor: color,
            size: 50,
            iconSize: 24,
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
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: nb.ink,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: nb.mutedInk,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(Icons.arrow_forward_rounded, color: nb.ink, size: 20),
        ],
      ),
    );
  }
}
