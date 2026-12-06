import 'package:flutter/material.dart';
import '../../theme/neo_brutal_theme.dart';
//import '../../widgets/core/app_bottom_nav_bar.dart';
import '../../widgets/neo/neo_button.dart';
import '../../widgets/neo/neo_scaffold.dart';
import '../menu/widgets/game_mode_card.dart';

class OnlineModesScreen extends StatelessWidget {
  const OnlineModesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    final width = MediaQuery.of(context).size.width;
    final crossAxisCount = width > 600 ? 2 : 1;

    return NeoScaffold(
      //bottomNavigationBar: const AppBottomNavBar(),
      appBar: const NeoAppBar(title: 'Modos Online'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Desafie Amigos',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: nb.ink,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Crie salas ou entre com o código PIN para competir ao vivo.',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: nb.mutedInk,
              ),
            ),
            const SizedBox(height: 14),
            NeoButton(
              fullWidth: true,
              height: 50,
              variant: NeoButtonVariant.gold,
              icon: Icons.pin_rounded,
              label: 'ENTRAR EM SALA COM CÓDIGO',
              onPressed: () => Navigator.pushNamed(context, '/join-room'),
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
                  icon: Icons.group_rounded,
                  title: 'Modo Equipa',
                  description: 'Equipas de até 16 jogadores em várias categorias.',
                  players: '4-16',
                  duration: '15-30m',
                  categories: 'Livre',
                  badge: 'Popular',
                  gameMode: 'team',
                ),
                GameModeCard(
                  icon: Icons.flash_on_rounded,
                  title: 'Duelo 1v1',
                  description: 'Confronto direto de velocidade e conhecimento.',
                  players: '2',
                  duration: '5-15m',
                  categories: 'Livre',
                  badge: 'Rápido',
                  gameMode: 'duel',
                ),
                GameModeCard(
                  icon: Icons.emoji_emotions_rounded,
                  title: 'Arena (Kahoot)',
                  description: 'Todos respondem à mesma pergunta ao mesmo tempo.',
                  players: '2-20',
                  duration: '10-20m',
                  categories: 'Ao vivo',
                  badge: 'Quente',
                  gameMode: 'kahoot',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
