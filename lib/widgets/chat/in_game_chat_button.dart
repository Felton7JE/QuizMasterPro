import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';
import '../../theme/neo_brutal_theme.dart';

/// Botão tátil para acionar o chat/reações em jogo com indicador de cooldown.
class InGameChatButton extends StatelessWidget {
  final VoidCallback onTap;
  final int cooldownSecondsRemaining;
  final int totalCooldownSeconds;

  const InGameChatButton({
    super.key,
    required this.onTap,
    this.cooldownSecondsRemaining = 0,
    this.totalCooldownSeconds = 8,
  });

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    final isCoolingDown = cooldownSecondsRemaining > 0;

    return Semantics(
      button: !isCoolingDown,
      enabled: !isCoolingDown,
      label: isCoolingDown
          ? 'Chat rápido indisponível, aguarda $cooldownSecondsRemaining segundos'
          : 'Abrir chat rápido',
      onTap: isCoolingDown ? null : onTap,
      child: ExcludeSemantics(
        child: GestureDetector(
          onTap: isCoolingDown ? null : onTap,
          child: Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: isCoolingDown ? nb.surfaceAlt : AppColors.accentGold,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isCoolingDown ? nb.border : AppColors.onBrightInk,
                width: 2,
              ),
              boxShadow: isCoolingDown ? const [] : nb.pillShadow(),
            ),
            alignment: Alignment.center,
            child: isCoolingDown
                ? Text(
                    '${cooldownSecondsRemaining}s',
                    style: TextStyle(
                      color: nb.mutedInk,
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  )
                : const Icon(
                    Icons.chat_bubble_rounded,
                    color: AppColors.onBrightInk,
                    size: 20,
                  ),
          ),
        ),
      ),
    );
  }
}
