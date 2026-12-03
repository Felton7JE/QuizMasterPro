import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/app_audio_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/neo_brutal_theme.dart';
import '../neo/neo_button.dart';
import '../neo/neo_card.dart';
import '../neo/neo_icon_tile.dart';
import '../neo/neo_pill.dart';

/// Item de recompensa para exibir no dialog animado.
class RewardItemData {
  final String title;
  final String? subtitle;
  final int coins;
  final int crystals;
  final String? itemName;
  final String? itemIcon;
  final IconData? mainIcon;
  final Color? mainColor;

  const RewardItemData({
    required this.title,
    this.subtitle,
    this.coins = 0,
    this.crystals = 0,
    this.itemName,
    this.itemIcon,
    this.mainIcon,
    this.mainColor,
  });
}

/// Dialog editorial de celebração ao coletar missões, títulos ou prêmios.
class RewardClaimDialog extends StatefulWidget {
  final RewardItemData reward;

  const RewardClaimDialog({
    super.key,
    required this.reward,
  });

  static Future<void> show(BuildContext context, RewardItemData reward) async {
    try {
      final audio = context.read<AppAudioService>();
      audio.playSfxPurchase();
      audio.triggerVibration(heavy: true);
    } catch (_) {}

    await showDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withValues(alpha: 0.7),
      builder: (ctx) => RewardClaimDialog(reward: reward),
    );
  }

  @override
  State<RewardClaimDialog> createState() => _RewardClaimDialogState();
}

class _RewardClaimDialogState extends State<RewardClaimDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
    );
    _scaleAnim = CurvedAnimation(parent: _controller, curve: Curves.easeOutBack);
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    final reward = widget.reward;
    final accent = reward.mainColor ?? AppColors.accentGold;

    return ScaleTransition(
      scale: _scaleAnim,
      child: Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        child: NeoCard(
          backgroundColor: nb.surface,
          borderRadius: 24,
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              NeoIconTile(
                icon: reward.mainIcon ?? Icons.emoji_events_rounded,
                backgroundColor: accent,
                size: 64,
                iconSize: 34,
                borderRadius: 18,
              ),
              const SizedBox(height: 16),
              Text(
                reward.title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: nb.ink,
                  fontSize: 21,
                  fontWeight: FontWeight.w900,
                ),
              ),
              if (reward.subtitle != null && reward.subtitle!.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  reward.subtitle!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: nb.mutedInk,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 18),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  if (reward.coins > 0)
                    NeoPill(
                      label: '+${reward.coins} Moedas',
                      icon: Icons.monetization_on_rounded,
                      backgroundColor: AppColors.accentGold,
                      textColor: AppColors.onBrightInk,
                      iconColor: AppColors.onBrightInk,
                      fontSize: 13,
                      tabularNumbers: true,
                    ),
                  if (reward.crystals > 0)
                    NeoPill(
                      label: '+${reward.crystals} Cristais',
                      icon: Icons.diamond_rounded,
                      backgroundColor: AppColors.accentSky,
                      textColor: AppColors.onBrightInk,
                      iconColor: AppColors.onBrightInk,
                      fontSize: 13,
                      tabularNumbers: true,
                    ),
                  if (reward.itemName != null)
                    NeoPill(
                      label: '${reward.itemIcon ?? '🎁'} ${reward.itemName!}',
                      backgroundColor: nb.pillPink,
                      textColor: nb.ink,
                      fontSize: 13,
                    ),
                ],
              ),
              const SizedBox(height: 22),
              NeoButton(
                fullWidth: true,
                variant: NeoButtonVariant.gold,
                label: 'INCRÍVEL!',
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
