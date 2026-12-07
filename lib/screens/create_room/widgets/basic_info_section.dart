import 'package:flutter/material.dart';
import '../../../theme/neo_brutal_theme.dart';
import '../../../widgets/neo/neo_card.dart';
import '../../../widgets/neo/neo_input_field.dart';

class BasicInfoSection extends StatelessWidget {
  final TextEditingController roomNameController;
  final TextEditingController passwordController;
  final int maxPlayers;
  final int teamCount;
  final String selectedMode;
  final ValueChanged<int?> onMaxPlayersChanged;
  final ValueChanged<int?>? onTeamCountChanged;

  const BasicInfoSection({
    super.key,
    required this.roomNameController,
    required this.passwordController,
    required this.maxPlayers,
    this.teamCount = 2,
    required this.selectedMode,
    required this.onMaxPlayersChanged,
    this.onTeamCountChanged,
  });

  static List<int> playerOptionsFor(String mode, int teams) {
    if (mode != 'team') return const [4, 6, 8, 10, 12, 16, 20, 24];
    switch (teams) {
      case 3:
        return const [6, 9, 12, 15, 18, 21, 24];
      case 4:
        return const [8, 12, 16, 20, 24];
      case 5:
        return const [10, 15, 20];
      case 6:
        return const [12, 18, 24];
      default:
        return const [4, 6, 8, 10, 12, 16, 20, 24];
    }
  }

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    return NeoCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'INFORMAÇÕES DA SALA',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.7,
              color: nb.mutedInk,
            ),
          ),
          const SizedBox(height: 12),
          NeoInputField(
            controller: roomNameController,
            labelText: 'Nome da Sala',
            hintText: 'Ex: Sala dos Amigos',
            prefixIcon: Icons.edit_rounded,
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Digite um nome para a sala';
              }
              if (value.length < 3) {
                return 'O nome deve ter pelo menos 3 caracteres';
              }
              return null;
            },
          ),
          const SizedBox(height: 12),
          NeoInputField(
            controller: passwordController,
            obscureText: true,
            labelText: 'Senha (Opcional)',
            hintText: 'Deixe vazio para sala pública',
            prefixIcon: Icons.lock_outline_rounded,
          ),
          if (selectedMode == 'team' && onTeamCountChanged != null) ...[
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              value: teamCount.clamp(2, 6),
              dropdownColor: nb.surface,
              style: TextStyle(color: nb.ink, fontWeight: FontWeight.w700),
              decoration: const InputDecoration(
                labelText: 'Número de Equipas',
              ),
              items: const [2, 3, 4, 5, 6].map((int value) {
                return DropdownMenuItem<int>(
                  value: value,
                  child: Text('$value equipas'),
                );
              }).toList(),
              onChanged: onTeamCountChanged,
            ),
          ],
          if (selectedMode != 'duel') ...[
            const SizedBox(height: 12),
            Builder(
              builder: (context) {
                final options = playerOptionsFor(selectedMode, teamCount);
                final safeValue = options.contains(maxPlayers) ? maxPlayers : options.first;
                return DropdownButtonFormField<int>(
                  key: ValueKey('max_players_${selectedMode}_$teamCount'),
                  value: safeValue,
                  dropdownColor: nb.surface,
                  style: TextStyle(color: nb.ink, fontWeight: FontWeight.w700),
                  decoration: const InputDecoration(
                    labelText: 'Máximo de Jogadores',
                  ),
                  items: options.map((int value) {
                    final perTeam = selectedMode == 'team' ? ' (${value ~/ teamCount} por equipa)' : '';
                    return DropdownMenuItem<int>(
                      value: value,
                      child: Text('$value jogadores$perTeam'),
                    );
                  }).toList(),
                  onChanged: onMaxPlayersChanged,
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}
