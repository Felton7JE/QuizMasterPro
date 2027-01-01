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

    return NeoScaffold(
      //bottomNavigationBar: const AppBottomNavBar(),
      appBar: const NeoAppBar(title: 'Modos Solo'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Aventura Solo',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: nb.ink,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Jogue no seu ritmo, derrote chefes e avance no passe da temporada.',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: nb.mutedInk,
              ),
            ),
            const SizedBox(height: 18),
            const GameModeGrid(
              children: [
                GameModeCard(
                  icon: Icons.map_rounded,
                  title: 'Aventura Solo',
                  description: 'Enfrente chefes e avance níveis no mapa',
                  players: 'Solo',
                  duration: 'Sem limite',
                  categories: 'Todas',
                  badge: 'Novo',
                  gameMode: 'solo',
                ),
                GameModeCard(
                  icon: Icons.workspace_premium_rounded,
                  title: 'Passe da Temporada',
                  description: 'Libere prêmios e fases temáticas',
                  players: 'Solo',
                  duration: 'Temporada',
                  categories: 'Temática',
                  badge: 'Evento',
                  gameMode: 'season',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
