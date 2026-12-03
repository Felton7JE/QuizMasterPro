import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/neo_brutal_theme.dart';
import '../../../widgets/neo/neo_card.dart';
import '../../../widgets/neo/neo_icon_tile.dart';
import '../../../widgets/neo/neo_pill.dart';

class ModeSelectionSection extends StatelessWidget {
  final String selectedMode;
  final VoidCallback onEditMode;

  const ModeSelectionSection({
    super.key,
    required this.selectedMode,
    required this.onEditMode,
  });

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    final (IconData icon, String title, String desc, Color color) =
        switch (selectedMode) {
      'duel' => (
          Icons.flash_on_rounded,
          'Duelo 1v1',
          'Confronto direto entre 2 jogadores',
          AppColors.accentPink,
        ),
      'kahoot' => (
          Icons.emoji_emotions_rounded,
          'Arena (Kahoot)',
          'Todos respondem simultaneamente',
          AppColors.accentGold,
        ),
      _ => (
          Icons.group_rounded,
          'Modo Equipa',
          'Duelos paralelos por disciplina entre equipas',
          AppColors.accentSky,
        ),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Modo Selecionado',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w900,
                color: nb.ink,
              ),
            ),
            NeoPill(label: 'Alterar', onTap: onEditMode),
          ],
        ),
        const SizedBox(height: 10),
        NeoCard(
          backgroundColor: nb.heroBg,
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  NeoIconTile(
                    icon: icon,
                    backgroundColor: color,
                    size: 46,
                    iconSize: 24,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: nb.ink,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          desc,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: nb.mutedInk,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.check_circle_rounded,
                    color: AppColors.accentMint,
                  ),
                ],
              ),
              if (selectedMode == 'team') ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: nb.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: nb.border, width: 1.4),
                  ),
                  child: Text(
                    '• Cada jogador enfrenta um adversário na sua disciplina.\n'
                    '• A equipa com mais vitórias individuais vence.',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: nb.mutedInk,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
