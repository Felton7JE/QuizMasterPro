import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/core/auth_provider.dart';
import '../../providers/solo/solo_provider.dart';
import '../../services/ad_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/neo_brutal_theme.dart';
import '../../utils/snackbar_utils.dart';
import '../neo/neo_button.dart';
import '../neo/neo_card.dart';
import '../neo/neo_icon_tile.dart';

/// Modal para recarregar energia assistindo anúncios premiados (+10, máx. 30/dia).
class EnergyRechargeModal extends StatefulWidget {
  const EnergyRechargeModal({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const EnergyRechargeModal(),
    );
  }

  @override
  State<EnergyRechargeModal> createState() => _EnergyRechargeModalState();
}

class _EnergyRechargeModalState extends State<EnergyRechargeModal> {
  bool _isProcessing = false;

  Future<void> _watchAdForEnergy() async {
    if (_isProcessing) return;
    final auth = context.read<AuthProvider>();
    final adService = context.read<AdService>();
    final user = auth.currentUser;
    if (user == null) return;

    if (user.energy >= 100) {
      AppSnackBar.showWarning(context, 'A tua energia já está cheia (100/100).');
      return;
    }
    if (user.dailyEnergyAdPoints >= user.dailyEnergyAdLimit) {
      AppSnackBar.showWarning(
        context,
        'Limite diário de ${user.dailyEnergyAdLimit} por anúncios atingido hoje!',
      );
      return;
    }

    setState(() => _isProcessing = true);

    await adService.showRewardedAd(
      onUserEarnedReward: () async {
        final res = await auth.claimEnergyAdReward();
        if (!mounted) return;
        if (res['success'] == true) {
          try {
            final soloProv = context.read<SoloProvider>();
            if (soloProv.mapData != null) {
              await soloProv.fetchMapProgress();
            }
          } catch (_) {}
          if (!mounted) return;
          AppSnackBar.showReward(
            context,
            res['message']?.toString() ?? '+10 de Energia adicionada!',
          );
        } else {
          AppSnackBar.showError(
            context,
            res['message']?.toString() ?? 'Não foi possível recarregar energia.',
          );
        }
      },
      onError: (msg) {
        if (!mounted) return;
        AppSnackBar.showError(context, msg);
      },
    );

    if (mounted) {
      setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    final auth = context.watch<AuthProvider>();
    final user = auth.currentUser;
    final energy = user?.energy ?? 0;
    final usedToday = user?.dailyEnergyAdPoints ?? 0;
    final dailyLimit = user?.dailyEnergyAdLimit ?? 30;
    final remainingAds = ((dailyLimit - usedToday) / 10).floor().clamp(0, 3);
    final isFull = energy >= 100;
    final isLimitReached = usedToday >= dailyLimit;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
      decoration: BoxDecoration(
        color: nb.background,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(
          top: BorderSide(color: nb.border, width: 2.2),
          left: BorderSide(color: nb.border, width: 2),
          right: BorderSide(color: nb.border, width: 2),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 44,
            height: 5,
            decoration: BoxDecoration(
              color: nb.border,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const NeoIconTile(
                icon: Icons.bolt_rounded,
                backgroundColor: AppColors.accentSky,
                size: 46,
                iconSize: 24,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Recarregar Energia',
                      style: TextStyle(
                        color: nb.ink,
                        fontSize: 19,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      'Assista 1 anúncio e ganhe +10 (máx. $dailyLimit/dia)',
                      style: TextStyle(
                        color: nb.mutedInk,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: Icon(Icons.close_rounded, color: nb.ink),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: 18),
          NeoCard(
            backgroundColor: nb.surface,
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Energia atual',
                      style: TextStyle(
                        color: nb.mutedInk,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '$energy / 100 ⚡',
                      style: TextStyle(
                        color: nb.ink,
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  height: 12,
                  decoration: BoxDecoration(
                    color: nb.surfaceAlt,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: nb.border, width: 1.5),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: FractionallySizedBox(
                        widthFactor: (energy / 100).clamp(0.0, 1.0),
                        child: Container(color: AppColors.accentSky),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Anúncios hoje: $usedToday / $dailyLimit',
                      style: TextStyle(
                        color: nb.mutedInk,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      remainingAds > 0
                          ? 'Restam $remainingAds'
                          : 'Limite atingido',
                      style: TextStyle(
                        color: remainingAds > 0
                            ? AppColors.accentMint
                            : AppColors.accentGold,
                        fontWeight: FontWeight.w900,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          NeoButton(
            fullWidth: true,
            height: 50,
            variant: NeoButtonVariant.mint,
            icon: Icons.play_circle_fill_rounded,
            isLoading: _isProcessing,
            label: isFull
                ? 'Energia Cheia (100/100)'
                : isLimitReached
                    ? 'Limite diário atingido'
                    : _isProcessing
                        ? 'Carregando anúncio...'
                        : 'Ver Anúncio (+10 Grátis)',
            onPressed: (_isProcessing || isFull || isLimitReached)
                ? null
                : _watchAdForEnergy,
          ),
          const SizedBox(height: 10),
          NeoButton(
            fullWidth: true,
            height: 44,
            variant: NeoButtonVariant.surface,
            icon: Icons.storefront_rounded,
            label: 'Recarga Total (100) na Loja',
            onPressed: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, '/store');
            },
          ),
        ],
      ),
    );
  }
}
