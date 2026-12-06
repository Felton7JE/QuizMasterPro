import 'package:flutter/material.dart';
import '../../theme/neo_brutal_theme.dart';
//import '../../widgets/core/app_bottom_nav_bar.dart';
import '../../widgets/neo/neo_scaffold.dart';
import '../menu/widgets/game_mode_card.dart';

class StudyModesScreen extends StatelessWidget {
  const StudyModesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    final width = MediaQuery.of(context).size.width;
    final crossAxisCount = width > 600 ? 2 : 1;

    return NeoScaffold(
      //bottomNavigationBar: const AppBottomNavBar(),
      appBar: const NeoAppBar(title: 'Modo Estudo'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Preparação & Estudo',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: nb.ink,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Envie PDFs ou tópicos e gere quizzes e flashcards com IA.',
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
                  icon: Icons.school_rounded,
                  title: 'Gerar com IA',
                  description:
                      'Crie testes e baralhos enviando tópicos ou PDFs.',
                  players: 'Solo',
                  duration: 'Flexível',
                  categories: 'Personalizado',
                  badge: 'Novo',
                  gameMode: 'study',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
