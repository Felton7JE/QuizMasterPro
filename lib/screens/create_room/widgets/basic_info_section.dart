import 'package:flutter/material.dart';
import '../../../theme/neo_brutal_theme.dart';
import '../../../widgets/neo/neo_card.dart';
import '../../../widgets/neo/neo_input_field.dart';

class BasicInfoSection extends StatelessWidget {
  final TextEditingController roomNameController;
  final TextEditingController passwordController;
  final int maxPlayers;
  final String selectedMode;
  final ValueChanged<int?> onMaxPlayersChanged;

  const BasicInfoSection({
    super.key,
    required this.roomNameController,
    required this.passwordController,
    required this.maxPlayers,
    required this.selectedMode,
    required this.onMaxPlayersChanged,
  });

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
          if (selectedMode != 'duel') ...[
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              initialValue: maxPlayers,
              dropdownColor: nb.surface,
              style: TextStyle(color: nb.ink, fontWeight: FontWeight.w700),
              decoration: const InputDecoration(
                labelText: 'Máximo de Jogadores',
              ),
              items: [4, 6, 8, 10, 12, 14, 16].map((int value) {
                return DropdownMenuItem<int>(
                  value: value,
                  child: Text('$value jogadores'),
                );
              }).toList(),
              onChanged: onMaxPlayersChanged,
            ),
          ],
        ],
      ),
    );
  }
}
