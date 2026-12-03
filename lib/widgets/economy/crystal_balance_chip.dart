import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/core/auth_provider.dart';
import '../../services/billing_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/neo_brutal_theme.dart';
import '../../utils/snackbar_utils.dart';
import '../neo/neo_button.dart';
import '../neo/neo_card.dart';
import '../neo/neo_icon_tile.dart';
import '../neo/neo_input_field.dart';
import '../neo/neo_pill.dart';

/// Pílula compacta de Cristais com atalho para a loja de cristais.
class CrystalBalanceChip extends StatelessWidget {
  final VoidCallback? onTap;
  final bool showAddButton;

  const CrystalBalanceChip({
    super.key,
    this.onTap,
    this.showAddButton = true,
  });

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    final auth = context.watch<AuthProvider>();
    final crystals = auth.currentUser?.crystals ?? 0;

    return NeoPill(
      label: showAddButton ? '$crystals +' : '$crystals',
      icon: Icons.diamond_rounded,
      backgroundColor: nb.pillPink,
      textColor: nb.ink,
      iconColor: AppColors.accentPink,
      tabularNumbers: true,
      onTap: onTap ?? () => _showGetCrystalsDialog(context),
    );
  }

  void _showGetCrystalsDialog(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => const CrystalShopModal(),
    );
  }
}

/// Modal para aquisição de Cristais via Google Play Billing ou código promocional.
class CrystalShopModal extends StatefulWidget {
  const CrystalShopModal({super.key});

  static List<BillingProductSpec> get crystalPacks => BillingService.crystalPacks;

  @override
  State<CrystalShopModal> createState() => _CrystalShopModalState();
}

class _CrystalShopModalState extends State<CrystalShopModal> {
  StreamSubscription<BillingEvent>? _billingSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final billing = context.read<BillingService>();
      billing.initialize();
      _billingSub = billing.events.listen((event) {
        if (!mounted) return;
        if (event.type == BillingEventType.success) {
          AppSnackBar.showSuccess(context, event.message);
        } else if (event.type == BillingEventType.error) {
          AppSnackBar.showError(context, event.message);
        } else {
          AppSnackBar.showInfo(context, event.message);
        }
      });
    });
  }

  @override
  void dispose() {
    _billingSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    final auth = context.watch<AuthProvider>();
    final billing = context.watch<BillingService>();
    final crystals = auth.currentUser?.crystals ?? 0;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.82,
      ),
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
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 16, 12),
            child: Column(
              children: [
                Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: nb.border,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    const NeoIconTile(
                      icon: Icons.diamond_rounded,
                      backgroundColor: AppColors.accentPink,
                      size: 44,
                      iconSize: 22,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Cristais',
                            style: TextStyle(
                              color: nb.ink,
                              fontSize: 19,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          Text(
                            'Para Estudo IA, Passe VIP e Cosméticos',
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
              ],
            ),
          ),
          Divider(color: nb.divider, height: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: NeoCard(
              backgroundColor: nb.heroBg,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Saldo disponível',
                    style: TextStyle(
                      color: nb.ink,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  NeoPill(
                    label: '$crystals Cristais',
                    icon: Icons.diamond_rounded,
                    backgroundColor: nb.pillPink,
                    iconColor: AppColors.accentPink,
                    tabularNumbers: true,
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: NeoCard(
              onTap: () => _showRedeemDialog(context),
              backgroundColor: nb.pillBlue,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.card_giftcard_rounded, color: nb.ink, size: 18),
                  const SizedBox(width: 8),
                  Text(
                    'Resgatar Código Promocional',
                    style: TextStyle(
                      color: nb.ink,
                      fontWeight: FontWeight.w900,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 20),
              itemCount: BillingService.crystalPacks.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (ctx, i) {
                final pack = BillingService.crystalPacks[i];
                final isPopular = pack.isPopular;
                final isBuyingThis = billing.purchasingProductId == pack.id;
                final displayPrice = billing.getDisplayPrice(pack.id);

                return NeoCard(
                  backgroundColor: isPopular ? nb.heroBg : nb.surface,
                  borderColor: isPopular ? AppColors.accentGold : nb.border,
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: isPopular ? AppColors.accentGold : nb.pillPink,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: nb.border, width: 1.6),
                        ),
                        alignment: Alignment.center,
                        child: Text(pack.icon, style: const TextStyle(fontSize: 22)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    '${pack.crystals} Cristais',
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: nb.ink,
                                      fontWeight: FontWeight.w900,
                                      fontSize: 15,
                                    ),
                                  ),
                                ),
                                if (pack.bonus > 0) ...[
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.accentMint,
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(
                                        color: AppColors.onBrightInk,
                                        width: 1.2,
                                      ),
                                    ),
                                    child: Text(
                                      '+${pack.bonus}',
                                      style: const TextStyle(
                                        color: AppColors.onBrightInk,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              pack.title,
                              style: TextStyle(
                                color: nb.mutedInk,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      NeoButton(
                        label: displayPrice,
                        height: 38,
                        fontSize: 12.5,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        variant: isPopular
                            ? NeoButtonVariant.gold
                            : NeoButtonVariant.primary,
                        isLoading: isBuyingThis,
                        onPressed: billing.isPurchasing
                            ? null
                            : () => billing.buyProduct(pack.id, auth),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _showRedeemDialog(BuildContext context) {
    final controller = TextEditingController();
    bool isLoading = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final nb = ctx.nb;
          return Dialog(
            backgroundColor: Colors.transparent,
            child: NeoCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Resgatar Código',
                    style: TextStyle(
                      color: nb.ink,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Insira o código promocional ganho em eventos.',
                    style: TextStyle(
                      color: nb.mutedInk,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 14),
                  NeoInputField(
                    controller: controller,
                    hintText: 'Ex: MEUQUIZ50',
                    textCapitalization: TextCapitalization.characters,
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: NeoButton(
                          label: 'Cancelar',
                          variant: NeoButtonVariant.surface,
                          onPressed: isLoading ? null : () => Navigator.pop(ctx),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: NeoButton(
                          label: 'Resgatar',
                          variant: NeoButtonVariant.gold,
                          isLoading: isLoading,
                          onPressed: isLoading
                              ? null
                              : () async {
                                  if (controller.text.trim().isEmpty) return;
                                  setDialogState(() => isLoading = true);
                                  final auth = ctx.read<AuthProvider>();
                                  final msg =
                                      await auth.redeemPromoCode(controller.text);
                                  if (ctx.mounted) {
                                    Navigator.pop(ctx);
                                    if (msg != null &&
                                        msg.contains('resgatado')) {
                                      AppSnackBar.showSuccess(ctx, msg);
                                    } else {
                                      AppSnackBar.showError(
                                          ctx, msg ?? 'Código inválido.');
                                    }
                                  }
                                },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
