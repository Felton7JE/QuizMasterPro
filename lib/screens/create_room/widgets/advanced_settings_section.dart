import 'package:flutter/material.dart';
import '../../../theme/neo_brutal_theme.dart';
import '../../../widgets/neo/neo_card.dart';
import '../../../widgets/neo/neo_pill.dart';

class AdvancedSettingsSection extends StatelessWidget {
  final bool showAdvanced;
  final bool allowSpectators;
  final bool enableChat;
  final bool showRealTimeRanking;
  final bool allowReconnection;

  final VoidCallback onToggleShowAdvanced;
  final ValueChanged<bool> onAllowSpectatorsChanged;
  final ValueChanged<bool> onEnableChatChanged;
  final ValueChanged<bool> onShowRealTimeRankingChanged;
  final ValueChanged<bool> onAllowReconnectionChanged;

  const AdvancedSettingsSection({
    super.key,
    required this.showAdvanced,
    required this.allowSpectators,
    required this.enableChat,
    required this.showRealTimeRanking,
    required this.allowReconnection,
    required this.onToggleShowAdvanced,
    required this.onAllowSpectatorsChanged,
    required this.onEnableChatChanged,
    required this.onShowRealTimeRankingChanged,
    required this.onAllowReconnectionChanged,
  });

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Opções Avançadas',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w900,
                color: nb.ink,
              ),
            ),
            NeoPill(
              label: showAdvanced ? 'Ocultar' : 'Mostrar',
              onTap: onToggleShowAdvanced,
            ),
          ],
        ),
        if (showAdvanced) ...[
          const SizedBox(height: 10),
          NeoCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                _buildSwitchTile(nb, 'Permitir Espectadores', allowSpectators,
                    onAllowSpectatorsChanged),
                Divider(color: nb.divider),
                _buildSwitchTile(
                    nb, 'Reações & Chat', enableChat, onEnableChatChanged),
                Divider(color: nb.divider),
                _buildSwitchTile(nb, 'Ranking em Tempo Real',
                    showRealTimeRanking, onShowRealTimeRankingChanged),
                Divider(color: nb.divider),
                _buildSwitchTile(nb, 'Permitir Reconexão', allowReconnection,
                    onAllowReconnectionChanged),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildSwitchTile(
    NeoBrutalTheme nb,
    String title,
    bool value,
    ValueChanged<bool> onChanged,
  ) {
    return SwitchListTile(
      value: value,
      onChanged: onChanged,
      title: Text(
        title,
        style: TextStyle(
          fontSize: 13.5,
          color: nb.ink,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
