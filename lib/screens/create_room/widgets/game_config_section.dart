import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/game/category_provider.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/neo_brutal_theme.dart';
import '../../../widgets/core/loading_logo.dart';
import '../../../widgets/core/responsive_chip.dart';
import '../../../widgets/neo/neo_card.dart';
import '../../../widgets/neo/neo_icon_tile.dart';
import '../../../widgets/neo/neo_segmented_control.dart';

class GameConfigSection extends StatelessWidget {
  final String selectedMode;
  final List<String> selectedTeamCategories;
  final String selectedCategory;
  final String teamAssignmentType;
  final String categoryAssignmentMode;
  final int maxPlayers;
  final String selectedDifficulty;
  final int questionTime;
  final int questionCount;
  final String selectedConnection;

  final ValueChanged<String> onTeamCategoryToggled;
  final ValueChanged<String> onCategoryChanged;
  final ValueChanged<String> onTeamAssignmentTypeChanged;
  final ValueChanged<String> onCategoryAssignmentModeChanged;
  final ValueChanged<int?> onMaxPlayersChanged;
  final ValueChanged<String> onDifficultyChanged;
  final ValueChanged<int?> onQuestionTimeChanged;
  final ValueChanged<int?> onQuestionCountChanged;
  final ValueChanged<String> onConnectionChanged;
  final int entryFee;
  final ValueChanged<int?> onEntryFeeChanged;

  const GameConfigSection({
    super.key,
    required this.selectedMode,
    required this.selectedTeamCategories,
    required this.selectedCategory,
    required this.teamAssignmentType,
    required this.categoryAssignmentMode,
    required this.maxPlayers,
    required this.selectedDifficulty,
    required this.questionTime,
    required this.questionCount,
    required this.selectedConnection,
    required this.onTeamCategoryToggled,
    required this.onCategoryChanged,
    required this.onTeamAssignmentTypeChanged,
    required this.onCategoryAssignmentModeChanged,
    required this.onMaxPlayersChanged,
    required this.onDifficultyChanged,
    required this.onQuestionTimeChanged,
    required this.onQuestionCountChanged,
    required this.onConnectionChanged,
    required this.entryFee,
    required this.onEntryFeeChanged,
  });

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Configurações da Partida',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w900,
            color: nb.ink,
          ),
        ),
        const SizedBox(height: 10),
        if (selectedMode == 'team') ...[
          NeoCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Disciplinas para Duelos (mín. 2)',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: nb.ink,
                  ),
                ),
                const SizedBox(height: 10),
                _buildCategoryWrap(context, isTeam: true),
                const SizedBox(height: 14),
                Text(
                  'Formação das Equipas',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: nb.ink,
                  ),
                ),
                const SizedBox(height: 8),
                _ChoiceOptionCard(
                  icon: Icons.person_pin_rounded,
                  color: AppColors.accentPink,
                  title: 'Jogador Escolhe Equipa',
                  subtitle: 'Cada jogador escolhe sua equipa ao entrar',
                  selected: teamAssignmentType == 'CHOOSE',
                  onTap: () => onTeamAssignmentTypeChanged('CHOOSE'),
                ),
                const SizedBox(height: 8),
                _ChoiceOptionCard(
                  icon: Icons.shuffle_rounded,
                  color: AppColors.accentMint,
                  title: 'Distribuição Automática',
                  subtitle: 'Host equilibra as equipas antes de iniciar',
                  selected: teamAssignmentType == 'RANDOM',
                  onTap: () => onTeamAssignmentTypeChanged('RANDOM'),
                ),
                const SizedBox(height: 12),
                Text(
                  'Atribuição de Disciplinas',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: nb.ink,
                  ),
                ),
                const SizedBox(height: 8),
                _ChoiceOptionCard(
                  icon: Icons.person_search_rounded,
                  color: AppColors.accentSky,
                  title: 'Jogador Escolhe Disciplina',
                  subtitle: 'Respeitando os limites da equipa',
                  selected: categoryAssignmentMode == 'MANUAL',
                  onTap: () => onCategoryAssignmentModeChanged('MANUAL'),
                ),
                const SizedBox(height: 8),
                _ChoiceOptionCard(
                  icon: Icons.casino_rounded,
                  color: AppColors.accentGold,
                  title: 'Sorteio Automático',
                  subtitle: 'Distribuição equilibrada pelo sistema',
                  selected: categoryAssignmentMode == 'AUTO',
                  onTap: () => onCategoryAssignmentModeChanged('AUTO'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          NeoCard(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<int>(
                    initialValue: maxPlayers ~/ 2,
                    dropdownColor: nb.surface,
                    style:
                        TextStyle(color: nb.ink, fontWeight: FontWeight.w700),
                    decoration: const InputDecoration(
                      labelText: 'Jogadores por Equipa',
                    ),
                    items: [2, 3, 4, 5, 6, 7, 8]
                        .map((v) => DropdownMenuItem(
                              value: v,
                              child: Text('$v jogadores'),
                            ))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) onMaxPlayersChanged(val * 2);
                    },
                  ),
                ),
                const SizedBox(width: 12),
                NeoCard(
                  backgroundColor: nb.pillGreen,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  child: Column(
                    children: [
                      Text(
                        '$maxPlayers Total',
                        style: TextStyle(
                          color: nb.ink,
                          fontWeight: FontWeight.w900,
                          fontSize: 13,
                        ),
                      ),
                      Text(
                        '2x${maxPlayers ~/ 2}',
                        style: TextStyle(
                          color: nb.mutedInk,
                          fontWeight: FontWeight.w700,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ] else
          NeoCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Categoria',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: nb.ink,
                  ),
                ),
                const SizedBox(height: 10),
                _buildCategoryWrap(context, isTeam: false),
              ],
            ),
          ),
        const SizedBox(height: 12),
        NeoCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Dificuldade',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: nb.ink,
                ),
              ),
              const SizedBox(height: 8),
              NeoSegmentedControl<String>(
                selectedValue: selectedDifficulty,
                onChanged: onDifficultyChanged,
                items: const [
                  NeoSegmentItem(value: 'easy', label: 'Fácil'),
                  NeoSegmentItem(value: 'medium', label: 'Médio'),
                  NeoSegmentItem(value: 'hard', label: 'Difícil'),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      initialValue: questionTime,
                      dropdownColor: nb.surface,
                      style:
                          TextStyle(color: nb.ink, fontWeight: FontWeight.w700),
                      decoration: const InputDecoration(
                        labelText: 'Tempo / Pergunta',
                      ),
                      items: [10, 15, 20, 30, 45, 60]
                          .map((v) => DropdownMenuItem(
                                value: v,
                                child: Text('${v}s'),
                              ))
                          .toList(),
                      onChanged: onQuestionTimeChanged,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      initialValue: questionCount,
                      dropdownColor: nb.surface,
                      style:
                          TextStyle(color: nb.ink, fontWeight: FontWeight.w700),
                      decoration: const InputDecoration(
                        labelText: 'Perguntas',
                      ),
                      items: [10, 15, 20, 25, 30]
                          .map((v) => DropdownMenuItem(
                                value: v,
                                child: Text('$v Qs'),
                              ))
                          .toList(),
                      onChanged: onQuestionCountChanged,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                initialValue: entryFee,
                dropdownColor: nb.surface,
                style: TextStyle(color: nb.ink, fontWeight: FontWeight.w700),
                decoration: const InputDecoration(
                  labelText: 'Taxa de Entrada (Moedas)',
                ),
                items: const [
                  DropdownMenuItem(value: 0, child: Text('Grátis (0 moedas)')),
                  DropdownMenuItem(value: 50, child: Text('50 moedas')),
                  DropdownMenuItem(value: 100, child: Text('100 moedas')),
                  DropdownMenuItem(value: 200, child: Text('200 moedas')),
                  DropdownMenuItem(value: 500, child: Text('500 moedas')),
                  DropdownMenuItem(value: 1000, child: Text('1000 moedas')),
                ],
                onChanged: onEntryFeeChanged,
              ),
            ],
          ),
        ),
      ],
    );
  }

  IconData _getCategoryIcon(String name) {
    switch (name.toUpperCase()) {
      case 'MATH':
        return Icons.calculate_rounded;
      case 'PORTUGUESE':
        return Icons.language_rounded;
      case 'HISTORY':
        return Icons.history_edu_rounded;
      case 'GEOGRAPHY':
        return Icons.public_rounded;
      case 'SCIENCE':
        return Icons.science_rounded;
      case 'ENGLISH':
        return Icons.chat_rounded;
      case 'POP_CULTURE':
        return Icons.movie_rounded;
      default:
        return Icons.category_rounded;
    }
  }

  Widget _buildCategoryWrap(BuildContext context, {required bool isTeam}) {
    final catProvider = Provider.of<CategoryProvider>(context);
    final categories = catProvider.categories;

    if (categories.isEmpty && catProvider.isLoading) {
      return const Center(child: LoadingLogo(size: 48));
    }

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: categories.map((cat) {
        final keyName = cat.name.toLowerCase();
        final isSelected = isTeam
            ? selectedTeamCategories
                .map((c) => c.toLowerCase())
                .contains(keyName)
            : selectedCategory.toLowerCase() == keyName;

        return ResponsiveChip(
          icon: _getCategoryIcon(cat.name),
          label: cat.displayName,
          isSelected: isSelected,
          showCheckmark: isTeam,
          onTap: () => isTeam
              ? onTeamCategoryToggled(keyName)
              : onCategoryChanged(keyName),
        );
      }).toList(),
    );
  }
}

class _ChoiceOptionCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  const _ChoiceOptionCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    return NeoCard(
      onTap: onTap,
      backgroundColor: selected ? nb.heroBg : nb.surfaceAlt,
      borderColor: selected ? color : nb.border,
      padding: const EdgeInsets.all(11),
      child: Row(
        children: [
          NeoIconTile(
            icon: icon,
            backgroundColor: color,
            size: 36,
            iconSize: 18,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    color: nb.ink,
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: nb.mutedInk,
                  ),
                ),
              ],
            ),
          ),
          if (selected)
            const Icon(Icons.check_circle_rounded, color: AppColors.accentMint),
        ],
      ),
    );
  }
}
