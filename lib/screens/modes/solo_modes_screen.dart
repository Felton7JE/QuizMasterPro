import 'package:flutter/material.dart';
import '../../theme/neo_brutal_theme.dart';
//import '../../widgets/core/app_bottom_nav_bar.dart';
import '../../widgets/neo/neo_scaffold.dart';
import '../menu/widgets/game_mode_card.dart';

class SoloModesScreen extends StatelessWidget {
  const SoloModesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    final width = MediaQuery.of(context).size.width;
    final crossAxisCount = width > 600 ? 2 : 1;

    return NeoScaffold(
      //bottomNavigationBar: const AppBottomNavBar(),
      appBar: const NeoAppBar(title: 'Modos Solo'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Aventura a Solo',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: nb.ink,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Jogue no seu ritmo, derrote bosses e avance no passe da temporada.',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: nb.mutedInk,
              ),
            ),
            const SizedBox(height: 18),
            GridView.count(
              crossAxisCount: crossAxisCount,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 14,
              mainAxisSpacing: 14,
              childAspectRatio: width > 600 ? 1.08 : 1.38,
              children: const [
                GameModeCard(
                  icon: Icons.map_rounded,
                  title: 'Aventura Solo',
                  description: 'Enfrente bosses e passe níveis no mapa',
                  players: 'Solo',
                  duration: 'Sem limite',
                  categories: 'Todas',
                  badge: 'Novo',
                  gameMode: 'solo',
                ),
                GameModeCard(
                  icon: Icons.workspace_premium_rounded,
                  title: 'Passe da Temporada',
                  description: 'Desbloqueie recompensas exclusivas',
                  players: 'Solo',
                  duration: 'Temporada',
                  categories: 'Temática',
                  badge: 'Evento',
                  gameMode: 'season',
                ),
                GameModeCard(
                  icon: Icons.quiz_rounded,
                  title: 'Modo Livre',
                  description: 'Treino infinito, sobrevivência e tempo',
                  players: 'Solo',
                  duration: 'Infinito',
                  categories: 'Livre',
                  gameMode: 'free',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
