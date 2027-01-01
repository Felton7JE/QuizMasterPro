import 'dart:async';
import 'package:flutter/material.dart';
import '../../widgets/core/app_bottom_nav_bar.dart';
import 'package:provider/provider.dart';
import '../../providers/core/auth_provider.dart';
import '../../providers/economy/season_provider.dart';
import '../../models/season_models.dart';
import '../../services/api_service.dart';
import '../../services/asset_manager_service.dart';
import '../../services/billing_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/neo_brutal_theme.dart';
import '../../utils/snackbar_utils.dart';
import '../../widgets/core/local_asset_image.dart';
import '../../widgets/economy/vip_badge_widget.dart';
import '../../widgets/economy/reward_claim_dialog.dart';
import '../../widgets/neo/neo_widgets.dart';
import 'package:quizmaster_pro/widgets/core/loading_logo.dart';

class SeasonPassScreen extends StatefulWidget {
  const SeasonPassScreen({super.key});

  @override
  State<SeasonPassScreen> createState() => _SeasonPassScreenState();
}

class _SeasonPassScreenState extends State<SeasonPassScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _vipPulseController;
  late Animation<double> _vipPulseAnim;
  bool _needsResourceDownload = false;
  bool _isCheckingResources = false;
  StreamSubscription<BillingEvent>? _billingSub;

  @override
  void initState() {
    super.initState();
    _vipPulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);

    _vipPulseAnim = Tween<double>(begin: 0.98, end: 1.05).animate(
      CurvedAnimation(parent: _vipPulseController, curve: Curves.easeInOut),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final auth = context.read<AuthProvider>();
      final prov = context.read<SeasonProvider>();
      final billing = context.read<BillingService>();
      billing.initialize();
      _billingSub = billing.events.listen((event) async {
        if (!mounted) return;
        if (event.type == BillingEventType.success &&
            event.productId == BillingService.vipPassId &&
            auth.currentUser != null) {
          await prov.fetchSeasonProgress(auth.currentUser!.id);
        }
        if (!mounted) return;
        if (event.type == BillingEventType.success) {
          AppSnackBar.showSuccess(context, event.message);
        } else if (event.type == BillingEventType.error) {
          AppSnackBar.showError(context, event.message);
        } else {
          AppSnackBar.showInfo(context, event.message);
        }
      });
      if (auth.currentUser != null) {
        if (prov.seasonData == null) {
          await prov.fetchSeasonProgress(auth.currentUser!.id);
        }
        _checkIfResourcesNeedDownload();
      }
    });
  }

  Future<void> _checkIfResourcesNeedDownload() async {
    if (_isCheckingResources) return;
    if (!mounted) return;
    setState(() {
      _isCheckingResources = true;
    });

    try {
      final prov = context.read<SeasonProvider>();
      final assetManager = context.read<AssetManagerService>();
      final season = prov.seasonData;

      if (season == null) {
        if (mounted) {
          setState(() {
            _isCheckingResources = false;
          });
        }
        return;
      }

      final urls = <String>{};
      void addResolved(String? rawUrl) {
        final resolved = ApiService.resolveImageUrl(rawUrl);
        if (resolved != null && resolved.startsWith('http')) {
          urls.add(resolved);
        }
      }

      addResolved(season.bannerUrl);
      addResolved(season.mapBackgroundUrl);
      for (final reward in season.rewards) {
        addResolved(reward.freeRewardImageUrl);
        addResolved(reward.premiumRewardImageUrl);
        addResolved(reward.bossImageUrl);
      }

      bool missingAny = false;
      for (final url in urls) {
        final path = await assetManager.getLocalPath(url);
        if (path == null && !assetManager.hasFailed(url)) {
          missingAny = true;
          break;
        }
      }

      if (mounted) {
        setState(() {
          _needsResourceDownload = missingAny;
          _isCheckingResources = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isCheckingResources = false;
        });
      }
    }
  }

  Widget _buildDownloadBanner() {
    if (!_needsResourceDownload) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: NeoCard(
        backgroundColor: AppColors.accentSky,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            NeoIconTile(
              icon: Icons.download_for_offline_rounded,
              backgroundColor: context.nb.surface,
              iconColor: context.nb.ink,
              size: 40,
              iconSize: 22,
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Recursos Adicionais da Temporada',
                    style: TextStyle(
                      color: AppColors.onBrightInk,
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                  Text(
                    'Baixe os avatares e temas da temporada atual.',
                    style: TextStyle(
                      color: AppColors.onBrightInk,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            NeoButton(
              label: 'Baixar',
              height: 36,
              fontSize: 12,
              variant: NeoButtonVariant.surface,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              onPressed: () {
                Navigator.pushNamed(context, '/resource-download').then((_) {
                  _checkIfResourcesNeedDownload();
                });
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _billingSub?.cancel();
    _vipPulseController.dispose();
    super.dispose();
  }

  void _showClaimCelebrationDialog(BuildContext context, String title, String? value) {
    int coins = 0;
    int crystals = 0;
    String? itemName;

    if (title.contains('Moedas') || (value != null && value.contains('Moeda'))) {
      coins = int.tryParse(value?.replaceAll(RegExp(r'[^0-9]'), '') ?? '') ?? 100;
    } else if (title.contains('Cristais') || (value != null && value.contains('Cristal'))) {
      crystals = int.tryParse(value?.replaceAll(RegExp(r'[^0-9]'), '') ?? '') ?? 10;
    } else {
      itemName = value ?? title;
    }

    RewardClaimDialog.show(
      context,
      RewardItemData(
        title: 'Recompensa do Passe!',
        subtitle: title,
        coins: coins,
        crystals: crystals,
        itemName: itemName,
        mainIcon: Icons.card_giftcard_rounded,
        mainColor: AppColors.accentGold,
      ),
    );
  }

  void _showBuyVipDialog(BuildContext context) {
    final auth = context.read<AuthProvider>();
    final billing = context.read<BillingService>();
    final userCrystals = auth.currentUser?.crystals ?? 0;
    const int vipCrystalCost = 50;
    final vipPrice = billing.getDisplayPrice(BillingService.vipPassId);

    showDialog(
      context: context,
      builder: (ctx) {
        final nb = ctx.nb;
        return AlertDialog(
          backgroundColor: nb.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: nb.border, width: 2.5),
          ),
          title: Row(
            children: [
              const NeoIconTile(
                icon: Icons.workspace_premium_rounded,
                backgroundColor: AppColors.accentGold,
                size: 38,
                iconSize: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Desbloquear VIP',
                  style: TextStyle(color: nb.ink, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Libere as recompensas VIP da temporada, 10 quizzes IA por dia e prêmios em dobro.',
                style: TextStyle(color: nb.mutedInk, fontSize: 13, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 14),
              NeoCard(
                backgroundColor: nb.background,
                borderColor: AppColors.accentGold,
                padding: const EdgeInsets.all(12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Compra direta:',
                        style: TextStyle(color: nb.mutedInk, fontWeight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(width: 8),
                    NeoPill(
                      label: vipPrice,
                      backgroundColor: AppColors.accentGold,
                      textColor: AppColors.onBrightInk,
                      tabularNumbers: true,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              NeoCard(
                backgroundColor: nb.background,
                borderColor: AppColors.accentSky,
                padding: const EdgeInsets.all(12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Ou com Cristais:',
                        style: TextStyle(color: nb.mutedInk, fontWeight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const NeoPill(
                      label: '💎 $vipCrystalCost Cristais',
                      backgroundColor: AppColors.accentSky,
                      textColor: AppColors.onBrightInk,
                      tabularNumbers: true,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Seu saldo atual: $userCrystals cristais',
                style: TextStyle(
                  color: userCrystals >= vipCrystalCost ? AppColors.accentMint : nb.mutedInk,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('Cancelar', style: TextStyle(color: nb.mutedInk, fontWeight: FontWeight.w700)),
            ),
            NeoButton(
              label: 'Usar $vipCrystalCost 💎',
              height: 40,
              fontSize: 12,
              variant: NeoButtonVariant.sky,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              onPressed: () async {
                Navigator.pop(ctx);
                if (auth.currentUser == null) return;

                final seasonProv = context.read<SeasonProvider>();
                final success = await seasonProv.buyVipPass(auth.currentUser!.id);
                if (!mounted) return;

                if (success) {
                  await auth.refreshUser();
                  if (!mounted) return;
                  AppSnackBar.showSuccess(
                    context,
                    'Parabéns! Passe VIP ativado com sucesso!',
                  );
                } else {
                  if (!mounted) return;
                  AppSnackBar.showError(
                    context,
                    seasonProv.error ?? 'Erro ao comprar Passe VIP.',
                  );
                }
              },
            ),
            NeoButton(
              label: 'Comprar ($vipPrice)',
              height: 40,
              fontSize: 12,
              variant: NeoButtonVariant.gold,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              onPressed: () {
                Navigator.pop(ctx);
                billing.buyProduct(BillingService.vipPassId, auth);
              },
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    final seasonProv = context.watch<SeasonProvider>();
    final data = seasonProv.seasonData;

    return NeoScaffold(
      bottomNavigationBar: const AppBottomNavBar(),
      appBar: NeoAppBar(title: data?.name ?? 'Passe de Temporada'),
      body: seasonProv.isLoading
          ? const Center(child: LoadingLogo(size: 56))
          : seasonProv.error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: NeoCard(
                      backgroundColor: nb.surface,
                      borderColor: AppColors.accentCoral,
                      child: Text(
                        'Erro: ${seasonProv.error}',
                        style: TextStyle(color: nb.ink, fontSize: 15, fontWeight: FontWeight.w700),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                )
              : data == null
                  ? Center(
                      child: NeoCard(
                        backgroundColor: nb.surface,
                        child: Text(
                          'Nenhuma temporada ativa no momento.',
                          style: TextStyle(color: nb.mutedInk, fontSize: 15, fontWeight: FontWeight.w700),
                        ),
                      ),
                    )
                  : _buildSeasonContent(context, data),
    );
  }

  Widget _buildSeasonContent(BuildContext context, SeasonResponse data) {
    final nb = context.nb;
    final int pointsInCurrentLevel = data.seasonPoints % 100;
    final double progressFraction = (pointsInCurrentLevel / 100.0).clamp(0.0, 1.0);
    final bannerUrl = ApiService.resolveImageUrl(data.bannerUrl);
    final hasBanner = bannerUrl != null && bannerUrl.isNotEmpty;

    return Column(
      children: [
        _buildDownloadBanner(),
        Container(
          margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          decoration: BoxDecoration(
            color: nb.heroBg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: nb.border, width: 2),
            boxShadow: nb.cardShadow(),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Stack(
              children: [
                if (hasBanner)
                  Positioned.fill(
                    child: ColorFiltered(
                      colorFilter: ColorFilter.mode(
                        Colors.black.withValues(alpha: 0.62),
                        BlendMode.darken,
                      ),
                      child: LocalAssetImage(
                        imageUrl: bannerUrl,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    children: [
                      Text(
                        data.description,
                        style: TextStyle(
                          color: hasBanner ? Colors.white : nb.mutedInk,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const NeoIconTile(
                            icon: Icons.star_rounded,
                            backgroundColor: AppColors.accentGold,
                            size: 40,
                            iconSize: 22,
                          ),
                          const SizedBox(width: 10),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Nível ${data.currentLevel}',
                                style: TextStyle(
                                  color: hasBanner ? Colors.white : nb.ink,
                                  fontSize: 26,
                                  fontWeight: FontWeight.w800,
                                  fontFeatures: const [FontFeature.tabularFigures()],
                                ),
                              ),
                              Text(
                                '${data.seasonPoints} PTs acumulados',
                                style: TextStyle(
                                  color: hasBanner ? Colors.white70 : nb.mutedInk,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                  fontFeatures: const [FontFeature.tabularFigures()],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: nb.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: nb.border, width: 2),
                        ),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Progresso do Nível',
                                  style: TextStyle(color: nb.mutedInk, fontSize: 11, fontWeight: FontWeight.w700),
                                ),
                                Text(
                                  '$pointsInCurrentLevel / 100 XP',
                                  style: TextStyle(
                                    color: nb.ink,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    fontFeatures: const [FontFeature.tabularFigures()],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Container(
                              height: 10,
                              decoration: BoxDecoration(
                                color: nb.background,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: nb.border, width: 1.5),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: TweenAnimationBuilder<double>(
                                  tween: Tween<double>(begin: 0.0, end: progressFraction),
                                  duration: const Duration(milliseconds: 900),
                                  curve: Curves.easeOutCubic,
                                  builder: (context, value, _) {
                                    return FractionallySizedBox(
                                      alignment: Alignment.centerLeft,
                                      widthFactor: value.clamp(0.0, 1.0),
                                      child: Container(color: AppColors.accentGold),
                                    );
                                  },
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      if (!data.isPremium)
                        AnimatedBuilder(
                          animation: _vipPulseAnim,
                          builder: (context, child) {
                            return Transform.scale(
                              scale: _vipPulseAnim.value,
                              child: NeoButton(
                                label: 'COMPRAR PASSE VIP',
                                icon: Icons.workspace_premium_rounded,
                                variant: NeoButtonVariant.gold,
                                fullWidth: true,
                                height: 46,
                                onPressed: () => _showBuyVipDialog(context),
                              ),
                            );
                          },
                        )
                      else
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(
                            color: AppColors.accentGold,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: nb.border, width: 2),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              VipBadge(scale: 1.0),
                              SizedBox(width: 8),
                              Text(
                                'PASSE VIP ATIVO',
                                style: TextStyle(
                                  color: AppColors.onBrightInk,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (data.exclusiveCategoryId != null) ...[
                        const SizedBox(height: 12),
                        NeoButton(
                          label: 'JOGAR TEMA DA TEMPORADA',
                          icon: Icons.local_fire_department_rounded,
                          variant: NeoButtonVariant.primary,
                          fullWidth: true,
                          height: 46,
                          onPressed: () => Navigator.pushNamed(context, '/season-map'),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: data.rewards.length,
            itemBuilder: (context, index) {
              final reward = data.rewards[index];
              final isUnlocked = data.currentLevel > reward.levelRequired;
              final hasSpecialPrize =
                  reward.premiumRewardImageUrl != null || reward.freeRewardImageUrl != null;

              return Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: NeoCard(
                  backgroundColor: nb.surface,
                  borderColor: hasSpecialPrize
                      ? (isUnlocked ? AppColors.accentGold : nb.border)
                      : (isUnlocked ? AppColors.accentSky : nb.border),
                  borderWidth: (hasSpecialPrize && isUnlocked) || isUnlocked ? 2.5 : 2,
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      _buildLevelBadge(reward, isUnlocked),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildRewardRow(
                              context,
                              'Grátis',
                              reward.freeRewardType,
                              reward.freeRewardValue,
                              reward.freeRewardImageUrl,
                              isUnlocked,
                              false,
                              reward.levelRequired,
                              data,
                            ),
                            if (reward.premiumRewardType != null) ...[
                              Divider(color: nb.divider, height: 14),
                              _buildRewardRow(
                                context,
                                'VIP',
                                reward.premiumRewardType,
                                reward.premiumRewardValue,
                                reward.premiumRewardImageUrl,
                                isUnlocked,
                                true,
                                reward.levelRequired,
                                data,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildRewardRow(
    BuildContext context,
    String tier,
    String? type,
    String? value,
    String? imageUrl,
    bool isUnlocked,
    bool isPremiumRow,
    int levelRequired,
    SeasonResponse data,
  ) {
    final nb = context.nb;
    if (type == null) return const SizedBox.shrink();

    IconData icon;
    Color iconBg;
    switch (type) {
      case 'COIN':
        icon = Icons.monetization_on_rounded;
        iconBg = AppColors.accentGold;
        break;
      case 'ENERGY':
        icon = Icons.bolt_rounded;
        iconBg = AppColors.accentSky;
        break;
      case 'AVATAR':
        icon = Icons.face_rounded;
        iconBg = AppColors.accentMint;
        break;
      case 'TITLE':
        icon = Icons.badge_rounded;
        iconBg = AppColors.accentPink;
        break;
      default:
        icon = Icons.card_giftcard_rounded;
        iconBg = AppColors.accentGold;
    }

    final isClaimed = isPremiumRow
        ? levelRequired <= data.lastClaimedPremiumLevel
        : levelRequired <= data.lastClaimedFreeLevel;

    var canClaim = isUnlocked && !isClaimed;
    if (isPremiumRow && !data.isPremium) {
      canClaim = false;
    }

    Widget trailing;
    if (canClaim) {
      trailing = NeoButton(
        label: 'Coletar',
        height: 34,
        fontSize: 11,
        variant: NeoButtonVariant.gold,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        onPressed: () async {
          final auth = context.read<AuthProvider>();
          final userId = auth.currentUser?.id;
          if (userId != null) {
            final success = await context
                .read<SeasonProvider>()
                .claimReward(userId, levelRequired, isPremiumRow);
            if (context.mounted && success) {
              _showClaimCelebrationDialog(context, tier, value);
            }
          }
        },
      );
    } else if (isClaimed) {
      trailing = const Icon(Icons.check_circle_rounded, color: AppColors.accentMint, size: 22);
    } else if (!isUnlocked) {
      trailing = Icon(Icons.lock_rounded, color: nb.mutedInk.withValues(alpha: 0.45), size: 20);
    } else {
      trailing = const Icon(Icons.lock_outline_rounded, color: AppColors.accentGold, size: 20);
    }

    final resolvedImageUrl = ApiService.resolveImageUrl(imageUrl);
    final hasValidImage = resolvedImageUrl != null && resolvedImageUrl.isNotEmpty;

    return Row(
      children: [
        SizedBox(
          width: 46,
          child: Text(
            tier,
            style: TextStyle(
              color: isPremiumRow ? AppColors.accentGold : nb.mutedInk,
              fontWeight: FontWeight.w800,
              fontSize: 12,
            ),
          ),
        ),
        hasValidImage
            ? Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: nb.border, width: 1.5),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(5),
                  child: isUnlocked
                      ? LocalAssetImage(imageUrl: resolvedImageUrl, fit: BoxFit.cover)
                      : ColorFiltered(
                          colorFilter: const ColorFilter.mode(Colors.grey, BlendMode.saturation),
                          child: LocalAssetImage(imageUrl: resolvedImageUrl, fit: BoxFit.cover),
                        ),
                ),
              )
            : NeoIconTile(
                icon: icon,
                backgroundColor: isUnlocked ? iconBg : nb.surfaceAlt,
                iconColor: isUnlocked ? AppColors.onBrightInk : nb.mutedInk,
                size: 28,
                iconSize: 15,
                borderRadius: 7,
              ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            value ?? 'Prêmio',
            style: TextStyle(
              color: isUnlocked ? nb.ink : nb.mutedInk,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 8),
        trailing,
      ],
    );
  }

  Widget _buildLevelBadge(SeasonReward reward, bool isUnlocked) {
    final nb = context.nb;
    final specialImageUrl = ApiService.resolveImageUrl(
      reward.premiumRewardImageUrl ?? reward.freeRewardImageUrl,
    );
    final hasSpecialImage = specialImageUrl != null && specialImageUrl.isNotEmpty;

    if (!hasSpecialImage) {
      final isCoinReward = reward.freeRewardType == 'COIN' || reward.premiumRewardType == 'COIN';
      return Container(
        width: 50,
        height: 50,
        decoration: BoxDecoration(
          color: isUnlocked ? AppColors.accentGold : nb.background,
          shape: BoxShape.circle,
          border: Border.all(color: nb.border, width: 2),
        ),
        child: Center(
          child: isCoinReward
              ? Icon(
                  Icons.monetization_on_rounded,
                  color: isUnlocked ? AppColors.onBrightInk : nb.mutedInk,
                  size: 26,
                )
              : Text(
                  '${reward.levelRequired}',
                  style: TextStyle(
                    color: isUnlocked ? AppColors.onBrightInk : nb.mutedInk,
                    fontWeight: FontWeight.w800,
                    fontSize: 17,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
        ),
      );
    }

    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.accentGold,
            border: Border.all(
              color: isUnlocked ? AppColors.accentGold : nb.border,
              width: 2.5,
            ),
          ),
          child: ClipOval(
            child: isUnlocked
                ? LocalAssetImage(imageUrl: specialImageUrl, fit: BoxFit.cover)
                : ColorFiltered(
                    colorFilter: const ColorFilter.mode(Colors.grey, BlendMode.saturation),
                    child: LocalAssetImage(imageUrl: specialImageUrl, fit: BoxFit.cover),
                  ),
          ),
        ),
        Positioned(
          bottom: -5,
          child: NeoPill(
            label: '${reward.levelRequired}',
            backgroundColor: AppColors.accentGold,
            textColor: AppColors.onBrightInk,
            fontSize: 10,
            tabularNumbers: true,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
          ),
        ),
      ],
    );
  }
}

