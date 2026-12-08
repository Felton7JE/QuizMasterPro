import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../widgets/core/app_bottom_nav_bar.dart';
import '../../widgets/core/meu_quiz_logo_text.dart';
import '../../providers/economy/store_provider.dart';
import '../../providers/core/auth_provider.dart';
import '../../services/billing_service.dart';
import '../../models/store_item.dart';
import '../../models/title_model.dart';
import '../../models/user_model.dart';
import '../../config/cosmetics_config.dart';
import '../../config/api_config.dart';
import '../../theme/app_colors.dart';
import '../../theme/neo_brutal_theme.dart';
import '../../utils/snackbar_utils.dart';
import '../../widgets/profile/cosmetic_avatar.dart';
import '../../widgets/economy/crystal_balance_chip.dart';
import '../../widgets/economy/vip_badge_widget.dart';
import '../../widgets/core/local_asset_image.dart';
import '../../widgets/neo/neo_widgets.dart';

// ============================================================
//  StoreScreen principal
// ============================================================
class StoreScreen extends StatefulWidget {
  final bool embedded;

  const StoreScreen({super.key, this.embedded = false});

  @override
  State<StoreScreen> createState() => _StoreScreenState();
}

class _StoreScreenState extends State<StoreScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  int _selectedCategoryIndex = 0; // 0 = Banners, 1 = Frases, etc.
  StreamSubscription<BillingEvent>? _billingSub;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<StoreProvider>().loadAllData();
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
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    final user = context.watch<AuthProvider>().currentUser;
    final coins = user?.coins ?? 0;
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 600;

    return NeoScaffold(
      bottomNavigationBar:
          widget.embedded ? null : const AppBottomNavBar(activeIndex: 2),
      appBar: NeoAppBar(
        showBack: false,
        titleWidget: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: MeuQuizLogoText(
            fontSize: isSmallScreen ? 16 : 20,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Baixar Recursos',
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
            iconSize: 20,
            icon: Icon(Icons.download_for_offline_rounded, color: nb.ink),
            onPressed: () {
              Navigator.pushNamed(context, '/resource-download');
            },
          ),
          _CoinsWidget(coins: coins),
          const SizedBox(width: 4),
          const CrystalBalanceChip(),
          const SizedBox(width: 8),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: Container(
            decoration: BoxDecoration(
              color: nb.surface,
              border: Border(
                top: BorderSide(color: nb.divider, width: 1.5),
                bottom: BorderSide(color: nb.border, width: 2),
              ),
            ),
            child: TabBar(
              controller: _tabController,
              indicatorColor: AppColors.accentPink,
              indicatorWeight: 3,
              labelColor: nb.ink,
              unselectedLabelColor: nb.mutedInk,
              labelStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
              unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              tabs: const [
                Tab(text: 'Cosméticos'),
                Tab(text: 'Títulos'),
                Tab(text: 'Cristais & VIP'),
              ],
            ),
          ),
        ),
      ),
      body: Consumer<StoreProvider>(
        builder: (context, store, _) {
          if (store.isLoading) return _buildShimmerGrid();
          if (store.error != null) return _buildErrorState(store);
          return TabBarView(
            controller: _tabController,
            children: [
              _buildCosmeticsTab(store),
              _buildTitlesTab(store),
              _buildCrystalsAndVipTab(context, store),
            ],
          );
        },
      ),
    );
  }

  List<Widget> _buildCarousels(
    List<StoreItem> items,
    StoreProvider store,
    Widget Function(StoreItem item) cardBuilder,
  ) {
    final nb = context.nb;
    if (items.isEmpty) {
      return [
        const SliverToBoxAdapter(child: _EmptyState(message: 'Nenhum item disponível.')),
      ];
    }

    final slivers = <Widget>[];
    final featured = items.toList()..sort((a, b) => b.id.compareTo(a.id));
    final topFeatured = featured.take(5).toList();
    if (topFeatured.isNotEmpty) {
      slivers.add(
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                child: Text(
                  'Itens em Destaque',
                  style: TextStyle(color: nb.ink, fontSize: 17, fontWeight: FontWeight.w800),
                ),
              ),
              SizedBox(
                height: 260,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: topFeatured.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 14),
                  itemBuilder: (_, i) => SizedBox(width: 164, child: cardBuilder(topFeatured[i])),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      );
    }

    const rarities = ['LEGENDARY', 'EPIC', 'RARE', 'COMMON'];
    for (final rarity in rarities) {
      final rarityItems = items.where((i) => i.rarity.toUpperCase() == rarity).toList();
      if (rarityItems.isEmpty) continue;

      final Color rarityColor;
      final String rarityLabel;
      switch (rarity) {
        case 'LEGENDARY':
          rarityColor = AppColors.accentGold;
          rarityLabel = 'Lendário';
          break;
        case 'EPIC':
          rarityColor = AppColors.accentPinkSoft;
          rarityLabel = 'Épico';
          break;
        case 'RARE':
          rarityColor = AppColors.accentSky;
          rarityLabel = 'Raro';
          break;
        default:
          rarityColor = nb.surfaceAlt;
          rarityLabel = 'Comum';
          break;
      }

      slivers.add(
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: NeoPill(
                  label: rarityLabel.toUpperCase(),
                  icon: Icons.star_rounded,
                  backgroundColor: rarityColor,
                  textColor: rarity == 'COMMON' ? nb.ink : AppColors.onBrightInk,
                  iconColor: rarity == 'COMMON' ? nb.ink : AppColors.onBrightInk,
                ),
              ),
              SizedBox(
                height: 260,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: rarityItems.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 14),
                  itemBuilder: (_, i) => SizedBox(width: 164, child: cardBuilder(rarityItems[i])),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      );
    }

    return slivers;
  }

  Widget _buildCosmeticsTab(StoreProvider store) {
    final bannerItems = [
      ...store.availableItems.where((i) => i.type == 'BANNER'),
      ...store.purchasedItems.where((i) => i.type == 'BANNER'),
    ];
    final phraseItems = [
      ...store.availableItems.where((i) => i.type == 'TEXT_PHRASE'),
      ...store.purchasedItems.where((i) => i.type == 'TEXT_PHRASE'),
    ];
    final emoteItems = [
      ...store.availableItems.where((i) => i.type == 'EMOTE' || i.type == 'EMOJI'),
      ...store.purchasedItems.where((i) => i.type == 'EMOTE' || i.type == 'EMOJI'),
    ];
    final avatarItems = [
      ...store.availableItems.where((i) => i.type == 'AVATAR'),
      ...store.purchasedItems.where((i) => i.type == 'AVATAR'),
    ];
    final frameItems = [
      ...store.availableItems.where((i) => i.type == 'PROFILE_FRAME'),
      ...store.purchasedItems.where((i) => i.type == 'PROFILE_FRAME'),
    ];
    final extraItems = [
      ...store.availableItems.where((i) => ['ENERGY_REFILL', 'XP_BOOST'].contains(i.type)),
      ...store.purchasedItems.where((i) => ['ENERGY_REFILL', 'XP_BOOST'].contains(i.type)),
    ];

    final hasBanners = bannerItems.isNotEmpty;
    final hasPhrases = phraseItems.isNotEmpty;
    final hasEmotes = emoteItems.isNotEmpty;
    final hasAvatars = avatarItems.isNotEmpty;
    final hasFrames = frameItems.isNotEmpty;

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _CategoryChip(
                    label: 'Banners',
                    icon: Icons.image_rounded,
                    isSelected: _selectedCategoryIndex == 0,
                    activeColor: AppColors.accentPink,
                    onTap: () => setState(() => _selectedCategoryIndex = 0),
                  ),
                  const SizedBox(width: 8),
                  _CategoryChip(
                    label: 'Frases',
                    icon: Icons.chat_bubble_rounded,
                    isSelected: _selectedCategoryIndex == 1,
                    activeColor: AppColors.accentSky,
                    onTap: () => setState(() => _selectedCategoryIndex = 1),
                  ),
                  const SizedBox(width: 8),
                  _CategoryChip(
                    label: 'Emojis',
                    icon: Icons.sentiment_satisfied_alt_rounded,
                    isSelected: _selectedCategoryIndex == 2,
                    activeColor: AppColors.accentGold,
                    onTap: () => setState(() => _selectedCategoryIndex = 2),
                  ),
                  const SizedBox(width: 8),
                  _CategoryChip(
                    label: 'Avatares',
                    icon: Icons.face_rounded,
                    isSelected: _selectedCategoryIndex == 3,
                    activeColor: AppColors.accentMint,
                    onTap: () => setState(() => _selectedCategoryIndex = 3),
                  ),
                  const SizedBox(width: 8),
                  _CategoryChip(
                    label: 'Molduras',
                    icon: Icons.crop_square_rounded,
                    isSelected: _selectedCategoryIndex == 4,
                    activeColor: AppColors.accentCoral,
                    onTap: () => setState(() => _selectedCategoryIndex = 4),
                  ),
                  const SizedBox(width: 8),
                  _CategoryChip(
                    label: 'Extras',
                    icon: Icons.star_rounded,
                    isSelected: _selectedCategoryIndex == 5,
                    activeColor: AppColors.accentLime,
                    onTap: () => setState(() => _selectedCategoryIndex = 5),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (_selectedCategoryIndex == 0) ...[
          _buildSectionHeader('Banners', Icons.image_rounded, AppColors.accentPink, lightInk: true),
          if (!hasBanners)
            const SliverToBoxAdapter(child: _EmptyState(message: 'Nenhum banner disponível.'))
          else
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverGrid(
                delegate: SliverChildBuilderDelegate(
                  (ctx, i) => _BannerCard(
                    item: bannerItems[i],
                    isPurchased: store.purchasedItems.contains(bannerItems[i]),
                    store: store,
                    onBuy: () => _handleBuy(bannerItems[i], store),
                    onEquip: () => _handleEquip(bannerItems[i], store),
                  ),
                  childCount: bannerItems.length,
                ),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 0.65,
                ),
              ),
            ),
        ] else if (_selectedCategoryIndex == 1) ...[
          _buildSectionHeader('Frases Provocativas', Icons.chat_bubble_rounded, AppColors.accentSky),
          if (!hasPhrases)
            const SliverToBoxAdapter(child: _EmptyState(message: 'Nenhuma frase disponível.'))
          else
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (ctx, i) => _PhraseCard(
                    item: phraseItems[i],
                    isPurchased: store.purchasedItems.contains(phraseItems[i]),
                    store: store,
                    onBuy: () => _handleBuy(phraseItems[i], store),
                    onEquip: () => _handleEquip(phraseItems[i], store),
                  ),
                  childCount: phraseItems.length,
                ),
              ),
            ),
        ] else if (_selectedCategoryIndex == 2) ...[
          _buildSectionHeader('Emojis & Reações', Icons.sentiment_satisfied_alt_rounded, AppColors.accentGold),
          if (!hasEmotes)
            const SliverToBoxAdapter(child: _EmptyState(message: 'Nenhum emoji disponível no momento.'))
          else
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverGrid(
                delegate: SliverChildBuilderDelegate(
                  (ctx, i) => _EmoteCard(
                    item: emoteItems[i],
                    isPurchased: store.purchasedItems.any((p) => p.id == emoteItems[i].id),
                    store: store,
                    onBuy: () => _handleBuy(emoteItems[i], store),
                    onEquip: () => _handleEquip(emoteItems[i], store),
                  ),
                  childCount: emoteItems.length,
                ),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 0.84,
                ),
              ),
            ),
        ] else if (_selectedCategoryIndex == 3) ...[
          if (!hasAvatars)
            const SliverToBoxAdapter(child: _EmptyState(message: 'Nenhum avatar disponível.'))
          else ...() {
            final Map<String, List<StoreItem>> groupedAvatares = {};
            for (final item in avatarItems) {
              groupedAvatares.putIfAbsent(item.rarity, () => []).add(item);
            }

            final rarities = [
              {'name': 'Básico', 'icon': Icons.person_outline_rounded, 'color': AppColors.accentSky},
              {'name': 'Comum', 'icon': Icons.face_rounded, 'color': AppColors.accentSky},
              {'name': 'Incomum', 'icon': Icons.videogame_asset_rounded, 'color': AppColors.accentMint},
              {'name': 'Raro', 'icon': Icons.auto_awesome_rounded, 'color': AppColors.accentPinkSoft},
              {'name': 'Épico', 'icon': Icons.local_fire_department_rounded, 'color': AppColors.accentCoral},
              {'name': 'Lendário', 'icon': Icons.workspace_premium_rounded, 'color': AppColors.accentGold},
              {'name': 'Supremo', 'icon': Icons.diamond_rounded, 'color': AppColors.accentPink},
            ];

            final List<Widget> slivers = [];
            for (final r in rarities) {
              final rName = r['name'] as String;
              final groupItems = groupedAvatares[rName];
              if (groupItems != null && groupItems.isNotEmpty) {
                final color = r['color'] as Color;
                slivers.add(
                  _buildSectionHeader(
                    rName.toUpperCase(),
                    r['icon'] as IconData,
                    color,
                    lightInk: color == AppColors.accentPink,
                  ),
                );
                slivers.add(
                  SliverToBoxAdapter(
                    child: SizedBox(
                      height: 224,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: groupItems.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 14),
                        itemBuilder: (_, i) => SizedBox(
                          width: 156,
                          child: _AvatarCard(
                            item: groupItems[i],
                            isPurchased: store.purchasedItems.any((p) => p.id == groupItems[i].id),
                            store: store,
                            onBuy: () => _handleBuy(groupItems[i], store),
                            onEquip: () => _handleEquip(groupItems[i], store),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }
            }

            final predefinedKeys = rarities.map((e) => e['name'] as String).toSet();
            for (final key in groupedAvatares.keys) {
              if (!predefinedKeys.contains(key)) {
                final groupItems = groupedAvatares[key]!;
                slivers.add(_buildSectionHeader(key.toUpperCase(), Icons.face_rounded, AppColors.accentSky));
                slivers.add(
                  SliverToBoxAdapter(
                    child: SizedBox(
                      height: 224,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: groupItems.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 14),
                        itemBuilder: (_, i) => SizedBox(
                          width: 156,
                          child: _AvatarCard(
                            item: groupItems[i],
                            isPurchased: store.purchasedItems.any((p) => p.id == groupItems[i].id),
                            store: store,
                            onBuy: () => _handleBuy(groupItems[i], store),
                            onEquip: () => _handleEquip(groupItems[i], store),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }
            }
            return slivers;
          }(),
        ] else if (_selectedCategoryIndex == 4) ...[
          _buildSectionHeader('Molduras', Icons.crop_square_rounded, AppColors.accentCoral),
          if (!hasFrames)
            const SliverToBoxAdapter(child: _EmptyState(message: 'Nenhuma moldura disponível.'))
          else
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverGrid(
                delegate: SliverChildBuilderDelegate(
                  (ctx, i) => _FrameCard(
                    item: frameItems[i],
                    isPurchased: store.purchasedItems.any((p) => p.id == frameItems[i].id),
                    store: store,
                    onBuy: () => _handleBuy(frameItems[i], store),
                    onEquip: () => _handleEquip(frameItems[i], store),
                  ),
                  childCount: frameItems.length,
                ),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 0.82,
                ),
              ),
            ),
        ] else if (_selectedCategoryIndex == 5) ...[
          _buildSectionHeader('Itens Consumíveis', Icons.bolt_rounded, AppColors.accentMint),
          ..._buildCarousels(
            extraItems,
            store,
            (item) => _ExtraCard(
              item: item,
              isPurchased: store.purchasedItems.any((p) => p.id == item.id),
              store: store,
              onBuy: () => _handleBuy(item, store),
              onConsume: () => _handleConsume(item, store),
            ),
          ),
        ],
        const SliverToBoxAdapter(child: SizedBox(height: 32)),
      ],
    );
  }

  Widget _buildTitlesTab(StoreProvider store) {
    final nb = context.nb;
    return CustomScrollView(
      slivers: [
        if (store.earnedTitles.isNotEmpty) ...[
          _buildSectionHeader('Meus Títulos', Icons.workspace_premium_rounded, AppColors.accentGold),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (ctx, i) => _TitleCard(
                  title: store.earnedTitles[i],
                  isEarned: true,
                  store: store,
                  onEquip: () => _handleEquipTitle(store.earnedTitles[i], store),
                ),
                childCount: store.earnedTitles.length,
              ),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 12)),
        ],
        _buildSectionHeader('Títulos a Conquistar', Icons.lock_outline_rounded, nb.surfaceAlt),
        if (store.availableTitles.isEmpty)
          const SliverToBoxAdapter(
            child: _EmptyState(message: 'Todos os títulos foram conquistados!'),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (ctx, i) => _TitleCard(
                  title: store.availableTitles[i],
                  isEarned: false,
                  store: store,
                ),
                childCount: store.availableTitles.length,
              ),
            ),
          ),
        const SliverToBoxAdapter(child: SizedBox(height: 32)),
      ],
    );
  }

  Widget _buildSectionHeader(
    String title,
    IconData icon,
    Color tileColor, {
    bool lightInk = false,
  }) {
    final nb = context.nb;
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
        child: Row(
          children: [
            NeoIconTile(
              icon: icon,
              backgroundColor: tileColor,
              iconColor: lightInk
                  ? Colors.white
                  : (tileColor == nb.surfaceAlt ? nb.ink : AppColors.onBrightInk),
              size: 36,
              iconSize: 18,
            ),
            const SizedBox(width: 10),
            Text(
              title,
              style: TextStyle(
                color: nb.ink,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShimmerGrid() {
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.65,
      ),
      itemCount: 6,
      itemBuilder: (_, __) => const _ShimmerCard(),
    );
  }

  Widget _buildErrorState(StoreProvider store) {
    final nb = context.nb;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: NeoCard(
          backgroundColor: nb.surface,
          borderColor: AppColors.accentCoral,
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const NeoIconTile(
                icon: Icons.error_outline_rounded,
                backgroundColor: AppColors.accentCoral,
                size: 54,
                iconSize: 28,
              ),
              const SizedBox(height: 14),
              Text(
                store.error!,
                style: TextStyle(color: nb.mutedInk, fontWeight: FontWeight.w600),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 18),
              NeoButton(
                label: 'Tentar Novamente',
                icon: Icons.refresh_rounded,
                onPressed: () => store.loadAllData(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _getEquipLocation(StoreItem item) {
    switch (item.type) {
      case 'AVATAR':
        return 'Loja → Avatares ou Menu → Perfil';
      case 'PROFILE_FRAME':
        return 'Loja → Molduras ou Menu → Perfil';
      case 'BANNER':
        return 'Loja → Banners ou Menu → Perfil';
      case 'TEXT_PHRASE':
        return 'Loja → Frases ou Menu → Perfil';
      case 'EMOTE':
      case 'EMOJI':
        return 'Loja → Emojis ou Menu → Perfil';
      case 'ENERGY_REFILL':
      case 'XP_BOOST':
        return 'Loja → Extras (usa automaticamente)';
      default:
        return 'Loja → Cosméticos';
    }
  }

  IconData _getItemIcon(StoreItem item) {
    switch (item.type) {
      case 'AVATAR':
        return Icons.face_rounded;
      case 'PROFILE_FRAME':
        return Icons.crop_square_rounded;
      case 'BANNER':
        return Icons.image_rounded;
      case 'TEXT_PHRASE':
        return Icons.chat_bubble_rounded;
      case 'EMOTE':
      case 'EMOJI':
        return Icons.sentiment_satisfied_alt_rounded;
      case 'ENERGY_REFILL':
        return Icons.bolt_rounded;
      case 'XP_BOOST':
        return Icons.star_rounded;
      default:
        return Icons.shopping_bag_rounded;
    }
  }

  Future<bool> _showPurchaseConfirmDialog(StoreItem item) async {
    final resolvedUrl = ApiConfig.resolveAssetUrl(item.value);
    final isAvatar = item.type == 'AVATAR';
    final isEmote = item.type == 'EMOTE' || item.type == 'EMOJI';
    final isCrystals = item.currencyType == 'CRYSTALS';

    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) {
        final nb = ctx.nb;
        return Dialog(
          backgroundColor: Colors.transparent,
          child: NeoCard(
            backgroundColor: nb.surface,
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.accentGold,
                    border: Border.all(color: nb.border, width: 2.5),
                  ),
                  child: isAvatar && resolvedUrl != null
                      ? ClipOval(
                          child: LocalAssetImage(imageUrl: resolvedUrl, fit: BoxFit.cover),
                        )
                      : isEmote
                          ? Center(child: Text(item.value, style: const TextStyle(fontSize: 40)))
                          : Icon(_getItemIcon(item), size: 40, color: AppColors.onBrightInk),
                ),
                const SizedBox(height: 14),
                Text(
                  'Confirmar Compra',
                  style: TextStyle(
                    color: nb.mutedInk,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  item.name,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: nb.ink,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  item.description,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: nb.mutedInk, fontSize: 13),
                ),
                const SizedBox(height: 16),
                NeoPill(
                  label:
                      '${isCrystals ? '💎' : '🪙'} ${item.price} ${isCrystals ? 'cristais' : 'moedas'}',
                  backgroundColor: isCrystals ? AppColors.accentSky : AppColors.accentGold,
                  textColor: AppColors.onBrightInk,
                  fontSize: 15,
                  tabularNumbers: true,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: NeoButton(
                        label: 'Cancelar',
                        variant: NeoButtonVariant.surface,
                        fullWidth: true,
                        onPressed: () => Navigator.of(ctx).pop(false),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: NeoButton(
                        label: 'Confirmar',
                        variant: NeoButtonVariant.primary,
                        fullWidth: true,
                        onPressed: () => Navigator.of(ctx).pop(true),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
    return confirmed ?? false;
  }

  void _showPurchaseSuccessDialog(StoreItem item) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) {
        final nb = ctx.nb;
        return Dialog(
          backgroundColor: Colors.transparent,
          child: NeoCard(
            backgroundColor: nb.surface,
            borderColor: AppColors.accentMint,
            borderWidth: 2.5,
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const NeoIconTile(
                  icon: Icons.check_circle_rounded,
                  backgroundColor: AppColors.accentMint,
                  size: 60,
                  iconSize: 34,
                ),
                const SizedBox(height: 14),
                Text(
                  'Compra realizada!',
                  style: TextStyle(
                    color: nb.ink,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  item.name,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.accentMint,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 14),
                NeoCard(
                  backgroundColor: nb.background,
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      Text(
                        'Encontre seu item em:',
                        style: TextStyle(
                          color: nb.mutedInk,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(_getItemIcon(item), color: AppColors.accentPink, size: 18),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              _getEquipLocation(item),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: nb.ink,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                NeoButton(
                  label: 'Entendido!',
                  variant: NeoButtonVariant.primary,
                  fullWidth: true,
                  onPressed: () => Navigator.of(ctx).pop(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _handleBuy(StoreItem item, StoreProvider store) async {
    final confirmed = await _showPurchaseConfirmDialog(item);
    if (!confirmed || !mounted) return;

    final success = await store.buyItem(item);
    if (!mounted) return;

    if (success) {
      _showPurchaseSuccessDialog(item);
    } else {
      AppSnackBar.showError(context, store.error ?? 'Erro ao comprar item.');
    }
  }

  Future<void> _handleEquip(StoreItem item, StoreProvider store) async {
    final success = await store.equipItem(item);
    if (!mounted) return;
    if (success) {
      AppSnackBar.showSuccess(context, '${item.name} equipado!');
    } else if (store.error != null) {
      AppSnackBar.showWarning(context, store.error!);
    }
  }

  Future<void> _handleConsume(StoreItem item, StoreProvider store) async {
    final success = await store.consumeItem(item.type);
    if (!mounted) return;
    if (success) {
      AppSnackBar.showSuccess(context, '${item.name} usado com sucesso!');
    } else {
      AppSnackBar.showError(context, store.error ?? 'Erro ao usar item.');
    }
  }

  Future<void> _handleEquipTitle(TitleModel title, StoreProvider store) async {
    final success = await store.equipTitle(title);
    if (!mounted) return;
    if (success) {
      AppSnackBar.showReward(context, 'Título "${title.name}" equipado!');
    }
  }

  // ----------------------------------------------------------
  //  Tab de Cristais Mágicos 🔮 e Desbloqueio VIP
  // ----------------------------------------------------------
  Widget _buildCrystalsAndVipTab(BuildContext context, StoreProvider store) {
    final nb = context.nb;
    final auth = context.watch<AuthProvider>();
    final billing = context.watch<BillingService>();
    final user = auth.currentUser;
    final isVip = user?.isVip ?? false;
    final crystals = user?.crystals ?? 0;
    final isBuyingVip = billing.purchasingProductId == BillingService.vipPassId;
    final vipPrice = billing.getDisplayPrice(BillingService.vipPassId);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          NeoCard(
            backgroundColor: nb.heroBg,
            borderColor: isVip ? AppColors.accentGold : AppColors.accentPink,
            borderWidth: 2.5,
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const NeoIconTile(
                      icon: Icons.workspace_premium_rounded,
                      backgroundColor: AppColors.accentGold,
                      size: 46,
                      iconSize: 24,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Passe VIP Meu Quiz +',
                            style: TextStyle(
                              color: nb.ink,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 3),
                          if (isVip)
                            const VipBadge(scale: 0.9)
                          else
                            const NeoPill(
                              label: 'Desbloqueio Permanente',
                              backgroundColor: AppColors.accentGold,
                              textColor: AppColors.onBrightInk,
                              fontSize: 11,
                              padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  'Vantagens Exclusivas VIP:',
                  style: TextStyle(
                    color: nb.ink,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 8),
                _buildVipPerkRow(Icons.auto_awesome_rounded, '10 Quizzes de Estudo IA por dia (0 Cristais)'),
                _buildVipPerkRow(Icons.timer_outlined, 'Cooldown Ultrarrápido de apenas 3 minutos'),
                _buildVipPerkRow(Icons.verified_rounded, 'Selo VIP Dourado oficial em todos os modos e rankings'),
                _buildVipPerkRow(Icons.stars_rounded, 'Bónus de 2x XP e multiplicador de recompensas'),
                _buildVipPerkRow(Icons.block_rounded, 'Livre de anúncios obrigatórios ao fim das partidas'),
                const SizedBox(height: 16),
                if (isVip)
                  const SizedBox(
                    width: double.infinity,
                    child: NeoPill(
                      label: 'STATUS VIP ATIVO',
                      icon: Icons.check_circle_rounded,
                      backgroundColor: AppColors.accentMint,
                      textColor: AppColors.onBrightInk,
                      iconColor: AppColors.onBrightInk,
                      fontSize: 13,
                      padding: EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                    ),
                  )
                else
                  Column(
                    children: [
                      NeoButton(
                        label: isBuyingVip ? 'Processando...' : 'Ativar Passe VIP ($vipPrice)',
                        icon: Icons.workspace_premium_rounded,
                        variant: NeoButtonVariant.gold,
                        fullWidth: true,
                        height: 48,
                        isLoading: isBuyingVip,
                        onPressed: billing.isPurchasing
                            ? null
                            : () => billing.buyProduct(BillingService.vipPassId, auth),
                      ),
                      const SizedBox(height: 10),
                      NeoButton(
                        label: 'Ou desbloquear com 50 Cristais 💎',
                        variant: NeoButtonVariant.sky,
                        fullWidth: true,
                        height: 44,
                        onPressed: () => _buyVipWithCrystals(context, auth),
                      ),
                      const SizedBox(height: 6),
                      TextButton.icon(
                        onPressed: billing.isRestoring ? null : () => billing.restorePurchases(auth),
                        icon: Icon(Icons.restore_rounded, size: 16, color: nb.mutedInk),
                        label: Text(
                          billing.isRestoring ? 'Restaurando compras...' : 'Restaurar compras anteriores',
                          style: TextStyle(color: nb.mutedInk, fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _buildReferralCard(user, auth),
          const SizedBox(height: 16),
          _buildPromoCodeCard(context, auth),
          const SizedBox(height: 20),
          _buildCrystalToCoinConverterCard(context, auth),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Pacotes de Cristais Mágicos',
                style: TextStyle(
                  color: nb.ink,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              NeoPill(
                label: '💎 $crystals',
                backgroundColor: AppColors.accentSky,
                textColor: AppColors.onBrightInk,
                tabularNumbers: true,
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...BillingService.crystalPacks.map((pack) {
            final isPopular = pack.isPopular;
            final isBuyingThis = billing.purchasingProductId == pack.id;
            final displayPrice = billing.getDisplayPrice(pack.id);

            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: NeoCard(
                backgroundColor: nb.surface,
                borderColor: isPopular ? AppColors.accentGold : nb.border,
                borderWidth: isPopular ? 2.5 : 2,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: nb.background,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: nb.border, width: 1.5),
                      ),
                      child: Center(child: Text(pack.icon, style: const TextStyle(fontSize: 22))),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              Text(
                                '${pack.crystals} Cristais',
                                style: TextStyle(
                                  color: nb.ink,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
                                  fontFeatures: const [FontFeature.tabularFigures()],
                                ),
                              ),
                              if (pack.bonus > 0)
                                NeoPill(
                                  label: '+${pack.bonus} BÓNUS',
                                  backgroundColor: AppColors.accentMint,
                                  textColor: AppColors.onBrightInk,
                                  fontSize: 10,
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            pack.title,
                            style: TextStyle(color: nb.mutedInk, fontSize: 12, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    NeoButton(
                      label: displayPrice,
                      height: 40,
                      fontSize: 13,
                      variant: isPopular ? NeoButtonVariant.gold : NeoButtonVariant.primary,
                      isLoading: isBuyingThis,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      onPressed: billing.isPurchasing
                          ? null
                          : () => billing.buyProduct(pack.id, auth),
                    ),
                  ],
                ),
              ),
            );
          }),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildVipPerkRow(IconData icon, String text) {
    final nb = context.nb;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Icon(icon, color: AppColors.accentGold, size: 16),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(color: nb.mutedInk, fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReferralCard(UserModel? user, AuthProvider auth) {
    final nb = context.nb;
    final referralCode = user?.referralCode ?? 'QM-PRO';
    final count = user?.referralCount ?? 0;
    final inCycle = count % 5;
    final needed = 5 - inCycle;

    return NeoCard(
      backgroundColor: nb.surface,
      borderColor: AppColors.accentSky,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const NeoIconTile(
                icon: Icons.card_giftcard_rounded,
                backgroundColor: AppColors.accentSky,
                size: 42,
                iconSize: 22,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Convide Amigos & Ganhe Cristais',
                      style: TextStyle(
                        color: nb.ink,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'A cada 5 amigos = +15 Cristais',
                      style: TextStyle(
                        color: nb.mutedInk,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Partilha o teu código único com colegas. Quando eles se cadastrarem e resgatarem o teu código, vocês dois ganham!',
            style: TextStyle(color: nb.mutedInk, fontSize: 12, height: 1.4),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: nb.background,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: nb.border, width: 2),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'TEU CÓDIGO DE CONVITE',
                      style: TextStyle(
                        color: nb.mutedInk,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      referralCode,
                      style: TextStyle(
                        color: nb.ink,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 2,
                      ),
                    ),
                  ],
                ),
                NeoButton(
                  label: 'Copiar',
                  icon: Icons.copy_rounded,
                  height: 38,
                  fontSize: 12,
                  variant: NeoButtonVariant.gold,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: referralCode));
                    AppSnackBar.showSuccess(
                      context,
                      'Código de convite copiado para a área de transferência!',
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Progresso: $inCycle/5 convites',
                style: TextStyle(color: nb.ink, fontSize: 12, fontWeight: FontWeight.w800),
              ),
              Text(
                'Faltam $needed para +15 💎',
                style: const TextStyle(
                  color: AppColors.accentSky,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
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
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: (inCycle / 5.0).clamp(0.0, 1.0),
                child: Container(color: AppColors.accentSky),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Total de amigos convidados: $count',
            style: TextStyle(color: nb.mutedInk, fontSize: 11, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          NeoButton(
            label: 'Foste convidado? Resgatar Código (+5 💎)',
            icon: Icons.card_giftcard_rounded,
            variant: NeoButtonVariant.surface,
            fullWidth: true,
            height: 44,
            fontSize: 12,
            onPressed: () => _showRedeemReferralDialog(context, auth),
          ),
        ],
      ),
    );
  }

  void _showRedeemReferralDialog(BuildContext context, AuthProvider auth) {
    final controller = TextEditingController();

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
                icon: Icons.card_giftcard_rounded,
                backgroundColor: AppColors.accentSky,
                size: 36,
                iconSize: 18,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Resgatar Código',
                  style: TextStyle(color: nb.ink, fontSize: 17, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Insere o código de convite fornecido pelo teu amigo para receberes 5 Cristais Mágicos de boas-vindas!',
                style: TextStyle(color: nb.mutedInk, fontSize: 13),
              ),
              const SizedBox(height: 14),
              NeoInputField(
                controller: controller,
                hintText: 'QM-XXXXX',
                textCapitalization: TextCapitalization.characters,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('Cancelar', style: TextStyle(color: nb.mutedInk, fontWeight: FontWeight.w700)),
            ),
            NeoButton(
              label: 'Resgatar (+5 💎)',
              height: 40,
              fontSize: 12,
              variant: NeoButtonVariant.sky,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              onPressed: () async {
                final code = controller.text.trim();
                if (code.isEmpty) return;
                Navigator.pop(ctx);

                final message = await auth.applyReferralCode(code);
                if (context.mounted && message != null) {
                  if (message.contains('sucesso')) {
                    AppSnackBar.showSuccess(context, message);
                  } else {
                    AppSnackBar.showError(context, message);
                  }
                }
              },
            ),
          ],
        );
      },
    );
  }

  void _buyVipWithCrystals(BuildContext context, AuthProvider auth) {
    final user = auth.currentUser;
    if (user == null) return;

    if (user.crystals < 50) {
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
            title: Text(
              'Cristais Insuficientes',
              style: TextStyle(color: nb.ink, fontSize: 18, fontWeight: FontWeight.w800),
            ),
            content: Text(
              'Precisas de 50 Cristais para desbloquear o status VIP.\nTens atualmente ${user.crystals} Cristais.',
              style: TextStyle(color: nb.mutedInk),
            ),
            actions: [
              NeoButton(
                label: 'OK',
                height: 38,
                onPressed: () => Navigator.pop(ctx),
              ),
            ],
          );
        },
      );
      return;
    }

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
          title: Text(
            'Desbloquear VIP',
            style: TextStyle(color: nb.ink, fontSize: 18, fontWeight: FontWeight.w800),
          ),
          content: Text(
            'Desejas gastar 50 Cristais para ativar permanentemente o teu Passe VIP Meu Quiz +?',
            style: TextStyle(color: nb.mutedInk),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('Cancelar', style: TextStyle(color: nb.mutedInk, fontWeight: FontWeight.w700)),
            ),
            NeoButton(
              label: 'Confirmar (50 💎)',
              height: 40,
              fontSize: 12,
              variant: NeoButtonVariant.gold,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              onPressed: () async {
                Navigator.pop(ctx);
                final success = await auth.buyVip();
                if (!context.mounted) return;
                if (success) {
                  AppSnackBar.showReward(
                    context,
                    'Parabéns! O teu Status VIP foi ativado permanentemente!',
                  );
                } else {
                  AppSnackBar.showError(context, 'Erro ao ativar VIP. Tenta novamente mais tarde.');
                }
              },
            ),
          ],
        );
      },
    );
  }

  Widget _buildCrystalToCoinConverterCard(BuildContext context, AuthProvider auth) {
    final nb = context.nb;
    final user = auth.currentUser;
    final userCrystals = user?.crystals ?? 0;

    const packs = [
      {'crystals': 5, 'coins': 75, 'badge': ''},
      {'crystals': 15, 'coins': 250, 'badge': '+11%'},
      {'crystals': 50, 'coins': 900, 'badge': '+20%'},
      {'crystals': 100, 'coins': 2000, 'badge': 'MELHOR'},
    ];

    return NeoCard(
      backgroundColor: nb.surface,
      borderColor: AppColors.accentGold,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const NeoIconTile(
                icon: Icons.currency_exchange_rounded,
                backgroundColor: AppColors.accentGold,
                size: 40,
                iconSize: 20,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Converter Cristais em Moedas',
                      style: TextStyle(
                        color: nb.ink,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'Troque Cristais por Moedas com bónus nos pacotes maiores',
                      style: TextStyle(color: nb.mutedInk, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: packs.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 1.75,
            ),
            itemBuilder: (ctx, idx) {
              final pack = packs[idx];
              final crystalsCost = pack['crystals'] as int;
              final coinsGain = pack['coins'] as int;
              final badge = pack['badge'] as String;
              final canAfford = userCrystals >= crystalsCost;

              return NeoCard(
                backgroundColor: nb.background,
                borderColor: badge == 'MELHOR' ? AppColors.accentGold : nb.border,
                borderWidth: badge == 'MELHOR' ? 2.5 : 1.5,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                onTap: () async {
                  if (!canAfford) {
                    AppSnackBar.showError(
                      context,
                      'Cristais insuficientes. Precisas de $crystalsCost Cristais.',
                    );
                    return;
                  }

                  final confirm = await showDialog<bool>(
                    context: context,
                    builder: (dCtx) {
                      final dNb = dCtx.nb;
                      return AlertDialog(
                        backgroundColor: dNb.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                          side: BorderSide(color: dNb.border, width: 2.5),
                        ),
                        title: Text(
                          'Confirmar Conversão',
                          style: TextStyle(color: dNb.ink, fontWeight: FontWeight.w800),
                        ),
                        content: Text(
                          'Converter $crystalsCost Cristais em $coinsGain Moedas?',
                          style: TextStyle(color: dNb.mutedInk),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(dCtx, false),
                            child: Text('Cancelar', style: TextStyle(color: dNb.mutedInk)),
                          ),
                          NeoButton(
                            label: 'Converter',
                            variant: NeoButtonVariant.gold,
                            height: 38,
                            onPressed: () => Navigator.pop(dCtx, true),
                          ),
                        ],
                      );
                    },
                  );

                  if (confirm == true && context.mounted) {
                    final res = await auth.convertCrystalsToCoins(crystalsCost);
                    if (!context.mounted) return;
                    final msg = res['message']?.toString() ?? 'Conversão concluída!';
                    if (res['success'] == true) {
                      AppSnackBar.showSuccess(context, msg);
                    } else {
                      AppSnackBar.showError(context, msg);
                    }
                  }
                },
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '🪙 $coinsGain',
                          style: TextStyle(
                            color: nb.ink,
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        if (badge.isNotEmpty)
                          NeoPill(
                            label: badge,
                            backgroundColor:
                                badge == 'MELHOR' ? AppColors.accentGold : AppColors.accentMint,
                            textColor: AppColors.onBrightInk,
                            fontSize: 9,
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Por $crystalsCost 💎 Cristais',
                      style: TextStyle(
                        color: canAfford ? AppColors.accentSky : nb.mutedInk,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildPromoCodeCard(BuildContext context, AuthProvider auth) {
    final nb = context.nb;
    return NeoCard(
      backgroundColor: nb.surface,
      borderColor: AppColors.accentPink,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const NeoIconTile(
                icon: Icons.card_giftcard_rounded,
                backgroundColor: AppColors.accentPink,
                iconColor: Colors.white,
                size: 40,
                iconSize: 20,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Resgatar Código Promocional',
                      style: TextStyle(
                        color: nb.ink,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'Ganhe cristais via desenvolvedor ou eventos',
                      style: TextStyle(
                        color: nb.mutedInk,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          NeoButton(
            label: 'Resgatar Código',
            variant: NeoButtonVariant.primary,
            fullWidth: true,
            height: 44,
            onPressed: () => _showPromoCodeDialog(context, auth),
          ),
        ],
      ),
    );
  }

  void _showPromoCodeDialog(BuildContext context, AuthProvider auth) {
    final controller = TextEditingController();
    var isLoading = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) {
          final nb = ctx.nb;
          return AlertDialog(
            backgroundColor: nb.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(color: nb.border, width: 2.5),
            ),
            title: Text(
              'Código Promocional',
              style: TextStyle(color: nb.ink, fontWeight: FontWeight.w800),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Insira o código fornecido pelo desenvolvedor.',
                  style: TextStyle(color: nb.mutedInk, fontSize: 13),
                ),
                const SizedBox(height: 14),
                NeoInputField(
                  controller: controller,
                  hintText: 'Ex: VIP100',
                  textCapitalization: TextCapitalization.characters,
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: isLoading ? null : () => Navigator.pop(ctx),
                child: Text('Cancelar', style: TextStyle(color: nb.mutedInk)),
              ),
              NeoButton(
                label: 'Resgatar',
                isLoading: isLoading,
                height: 40,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                onPressed: isLoading
                    ? null
                    : () async {
                        if (controller.text.trim().isEmpty) return;
                        setState(() => isLoading = true);
                        final msg = await auth.redeemPromoCode(controller.text);
                        if (ctx.mounted) {
                          Navigator.pop(ctx);
                          if (msg != null && msg.contains('resgatado')) {
                            AppSnackBar.showSuccess(ctx, msg);
                          } else {
                            AppSnackBar.showError(ctx, msg ?? 'Erro.');
                          }
                        }
                      },
              ),
            ],
          );
        },
      ),
    );
  }
}

// ============================================================
//  Widgets utilitÃ¡rios reutilizÃ¡veis
// ============================================================

Color _contrastInkOn(Color bg) {
  return bg == AppColors.accentPink ? Colors.white : AppColors.onBrightInk;
}

/// Widget de moedas no header
class _CoinsWidget extends StatelessWidget {
  final int coins;
  const _CoinsWidget({required this.coins});

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    return NeoPill(
      label: _formatCoins(coins),
      icon: Icons.monetization_on_rounded,
      backgroundColor: nb.pillGold,
      textColor: nb.ink,
      iconColor: AppColors.accentGold,
      tabularNumbers: true,
    );
  }

  String _formatCoins(int c) {
    if (c >= 1000) return '${(c / 1000).toStringAsFixed(1)}k';
    return '$c';
  }
}

/// Chip de categoria Neo-Brutal
class _CategoryChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final Color activeColor;
  final VoidCallback onTap;

  const _CategoryChip({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.activeColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    final fg = isSelected ? _contrastInkOn(activeColor) : nb.ink;

    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: isSelected ? activeColor : nb.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: nb.border,
            width: isSelected ? 2 : 1.5,
          ),
          boxShadow: isSelected ? nb.pillShadow() : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: fg, size: 16),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: fg,
                fontWeight: FontWeight.w800,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Estado vazio
class _EmptyState extends StatelessWidget {
  final String message;
  const _EmptyState({required this.message});

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    return Padding(
      padding: const EdgeInsets.all(24),
      child: NeoCard(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
        backgroundColor: nb.surface,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            NeoIconTile(
              icon: Icons.inventory_2_outlined,
              backgroundColor: nb.surfaceAlt,
              iconColor: nb.mutedInk,
              size: 54,
              iconSize: 28,
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: nb.mutedInk,
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Botão partilhado de Compra / Equipar / Consumir na Loja
class _StoreActionButton extends StatelessWidget {
  final StoreItem item;
  final bool isPurchased;
  final bool isActive;
  final bool isBuying;
  final VoidCallback? onEquip;
  final Future<void> Function()? onBuy;
  final VoidCallback? onConsume;
  final Color equipColor;
  final String equippedLabel;
  final Color consumeColor;
  final IconData? consumeIcon;
  final String? consumeLabel;
  final bool showCurrencyWord;
  final bool compact;

  const _StoreActionButton({
    required this.item,
    required this.isPurchased,
    this.isActive = false,
    this.isBuying = false,
    this.onEquip,
    this.onBuy,
    this.onConsume,
    this.equipColor = AppColors.accentPink,
    this.equippedLabel = 'Equipado',
    this.consumeColor = AppColors.accentMint,
    this.consumeIcon,
    this.consumeLabel,
    this.showCurrencyWord = false,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    final padH = compact ? 10.0 : 12.0;
    final padV = compact ? 7.0 : 9.0;

    late Color bgColor;
    late Color fgColor;
    late VoidCallback? tapHandler;
    Widget content;

    if (onConsume != null && isPurchased) {
      bgColor = consumeColor;
      fgColor = _contrastInkOn(consumeColor);
      tapHandler = onConsume;
      content = Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (consumeIcon != null) ...[
            Icon(consumeIcon, color: fgColor, size: 15),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              consumeLabel ?? 'Usar',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: fgColor,
                fontWeight: FontWeight.w900,
                fontSize: 12,
              ),
            ),
          ),
        ],
      );
    } else if (isPurchased) {
      bgColor = isActive ? nb.surfaceAlt : equipColor;
      fgColor = isActive ? nb.mutedInk : _contrastInkOn(equipColor);
      tapHandler = isActive ? null : onEquip;
      content = Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isActive) ...[
            Icon(Icons.check_rounded, color: fgColor, size: 14),
            const SizedBox(width: 4),
          ],
          Text(
            isActive ? equippedLabel : 'Equipar',
            style: TextStyle(
              color: fgColor,
              fontWeight: FontWeight.w900,
              fontSize: 12,
            ),
          ),
        ],
      );
    } else {
      final isCrystals = item.currencyType == 'CRYSTALS';
      bgColor = isCrystals ? AppColors.accentSky : AppColors.accentGold;
      fgColor = AppColors.onBrightInk;
      tapHandler = isBuying ? null : () => onBuy?.call();
      content = isBuying
          ? SizedBox(
              width: 15,
              height: 15,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: fgColor,
              ),
            )
          : FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isCrystals
                        ? Icons.diamond_rounded
                        : Icons.monetization_on_rounded,
                    color: fgColor,
                    size: 14,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    showCurrencyWord
                        ? '${item.price} ${isCrystals ? 'cristais' : 'moedas'}'
                        : '${item.price}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: fgColor,
                      fontWeight: FontWeight.w900,
                      fontSize: 12.5,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            );
    }

    final isDisabled = tapHandler == null;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: tapHandler == null
            ? null
            : () {
                HapticFeedback.lightImpact();
                tapHandler!();
              },
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: padH, vertical: padV),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isDisabled ? nb.divider : nb.border,
              width: 1.8,
            ),
            boxShadow: isDisabled ? null : nb.buttonShadow(),
          ),
          child: content,
        ),
      ),
    );
  }
}

// ============================================================
//  Card de Banner
// ============================================================
class _BannerCard extends StatefulWidget {
  final StoreItem item;
  final bool isPurchased;
  final StoreProvider store;
  final Future<void> Function() onBuy;
  final VoidCallback onEquip;

  const _BannerCard({
    required this.item,
    required this.isPurchased,
    required this.store,
    required this.onBuy,
    required this.onEquip,
  });

  @override
  State<_BannerCard> createState() => _BannerCardState();
}

class _BannerCardState extends State<_BannerCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _anim;
  late Animation<double> _scale;
  bool _isBuying = false;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 120));
    _scale = Tween(begin: 1.0, end: 0.96)
        .animate(CurvedAnimation(parent: _anim, curve: Curves.easeInOut));
  }

  Future<void> _buy() async {
    if (_isBuying) return;
    setState(() => _isBuying = true);
    await widget.onBuy();
    if (mounted) setState(() => _isBuying = false);
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    final authProvider = context.watch<AuthProvider>();
    final isActive = authProvider.currentUser?.activeBannerId == widget.item.id;

    return GestureDetector(
      onTapDown: (_) => _anim.forward(),
      onTapUp: (_) => _anim.reverse(),
      onTapCancel: () => _anim.reverse(),
      child: ScaleTransition(
        scale: _scale,
        child: Container(
          decoration: BoxDecoration(
            color: nb.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isActive ? AppColors.accentPink : nb.border,
              width: isActive ? 2.5 : 2,
            ),
            boxShadow: isActive
                ? nb.cardShadow(color: AppColors.accentPink)
                : nb.cardShadow(),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Preview do banner real
              Expanded(
                child: ClipRRect(
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(14),
                    topRight: Radius.circular(14),
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      LocalAssetImage(
                        imageUrl: ApiConfig.resolveAssetUrl(
                              widget.item.value,
                              isThumb: true,
                            ) ??
                            '',
                        fit: BoxFit.cover,
                      ),
                      CustomPaint(painter: _GeometricPatternPainter()),
                      if (isActive)
                        Positioned(
                          top: 8,
                          right: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.accentMint,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: nb.border, width: 1.5),
                            ),
                            child: const Text(
                              'EQUIPADO',
                              style: TextStyle(
                                color: AppColors.onBrightInk,
                                fontSize: 9,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.7,
                              ),
                            ),
                          ),
                        ),
                      if (widget.isPurchased && !isActive)
                        Positioned(
                          top: 8,
                          right: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.accentPink,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: nb.border, width: 1.5),
                            ),
                            child: const Text(
                              'POSSUÍDO',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.7,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              Container(height: 1.5, color: nb.border),
              // Info e botão
              Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.item.name,
                      style: TextStyle(
                        color: nb.ink,
                        fontWeight: FontWeight.w900,
                        fontSize: 13,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.item.description,
                      style: TextStyle(color: nb.mutedInk, fontSize: 10.5),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: _StoreActionButton(
                        item: widget.item,
                        isPurchased: widget.isPurchased,
                        isActive: isActive,
                        isBuying: _isBuying,
                        onEquip: widget.onEquip,
                        onBuy: _buy,
                        equipColor: AppColors.accentPink,
                        compact: true,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
//  Card de Frase Provocativa
// ============================================================
class _PhraseCard extends StatefulWidget {
  final StoreItem item;
  final bool isPurchased;
  final StoreProvider store;
  final Future<void> Function() onBuy;
  final VoidCallback onEquip;

  const _PhraseCard({
    required this.item,
    required this.isPurchased,
    required this.store,
    required this.onBuy,
    required this.onEquip,
  });

  @override
  State<_PhraseCard> createState() => _PhraseCardState();
}

class _PhraseCardState extends State<_PhraseCard> {
  bool _isBuying = false;

  Future<void> _buy() async {
    if (_isBuying) return;
    setState(() => _isBuying = true);
    await widget.onBuy();
    if (mounted) setState(() => _isBuying = false);
  }

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    final storeProvider = context.watch<StoreProvider>();
    final isActive = storeProvider.isItemEquipped(widget.item.id);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: NeoCard(
        padding: const EdgeInsets.all(14),
        backgroundColor: nb.surface,
        borderColor: isActive ? AppColors.accentSky : nb.border,
        borderWidth: isActive ? 2.5 : 2,
        shadowColor: isActive ? AppColors.accentSky : null,
        child: Row(
          children: [
            const NeoIconTile(
              icon: Icons.chat_bubble_rounded,
              backgroundColor: AppColors.accentSky,
              iconColor: AppColors.onBrightInk,
              size: 48,
              iconSize: 22,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '"${widget.item.value}"',
                    style: TextStyle(
                      color: nb.ink,
                      fontWeight: FontWeight.w800,
                      fontSize: 13.5,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    widget.item.name,
                    style: TextStyle(color: nb.mutedInk, fontSize: 11.5),
                  ),
                  if (widget.isPurchased) ...[
                    const SizedBox(height: 6),
                    NeoPill(
                      label: isActive ? 'EQUIPADA' : 'POSSUÍDO',
                      backgroundColor:
                          isActive ? AppColors.accentMint : nb.pillBlue,
                      textColor: isActive ? AppColors.onBrightInk : nb.ink,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      fontSize: 10,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 10),
            _StoreActionButton(
              item: widget.item,
              isPurchased: widget.isPurchased,
              isActive: isActive,
              isBuying: _isBuying,
              onEquip: widget.onEquip,
              onBuy: _buy,
              equipColor: AppColors.accentSky,
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
//  Card de Emoji / Emote
// ============================================================
class _EmoteCard extends StatefulWidget {
  final StoreItem item;
  final bool isPurchased;
  final StoreProvider store;
  final Future<void> Function() onBuy;
  final VoidCallback onEquip;

  const _EmoteCard({
    required this.item,
    required this.isPurchased,
    required this.store,
    required this.onBuy,
    required this.onEquip,
  });

  @override
  State<_EmoteCard> createState() => _EmoteCardState();
}

class _EmoteCardState extends State<_EmoteCard> {
  bool _isBuying = false;

  Future<void> _buy() async {
    if (_isBuying) return;
    setState(() => _isBuying = true);
    await widget.onBuy();
    if (mounted) setState(() => _isBuying = false);
  }

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    final storeProvider = context.watch<StoreProvider>();
    final isActive = storeProvider.isItemEquipped(widget.item.id);

    return NeoCard(
      padding: const EdgeInsets.all(12),
      backgroundColor: nb.surface,
      borderColor: isActive ? AppColors.accentGold : nb.border,
      borderWidth: isActive ? 2.5 : 2,
      shadowColor: isActive ? AppColors.accentGold : null,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 62,
            height: 62,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isActive ? AppColors.accentGold : nb.surfaceAlt,
              shape: BoxShape.circle,
              border: Border.all(color: nb.border, width: 2),
              boxShadow: nb.pillShadow(),
            ),
            child: Text(
              widget.item.value,
              style: const TextStyle(fontSize: 32),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            widget.item.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: nb.ink,
              fontWeight: FontWeight.w800,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: _StoreActionButton(
              item: widget.item,
              isPurchased: widget.isPurchased,
              isActive: isActive,
              isBuying: _isBuying,
              onEquip: widget.onEquip,
              onBuy: _buy,
              equipColor: AppColors.accentGold,
              compact: true,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
//  Card de Título
// ============================================================
class _TitleCard extends StatelessWidget {
  final TitleModel title;
  final bool isEarned;
  final StoreProvider store;
  final VoidCallback? onEquip;

  const _TitleCard({
    required this.title,
    required this.isEarned,
    required this.store,
    this.onEquip,
  });

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    final authProvider = context.watch<AuthProvider>();
    final isActive = authProvider.currentUser?.activeTitleId == title.id;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: NeoCard(
        padding: const EdgeInsets.all(14),
        backgroundColor: nb.surface,
        borderColor: isActive ? AppColors.accentGold : nb.border,
        borderWidth: isActive ? 2.5 : 2,
        shadowColor: isActive ? AppColors.accentGold : null,
        child: Row(
          children: [
            NeoIconTile(
              icon: isEarned
                  ? Icons.workspace_premium_rounded
                  : Icons.lock_rounded,
              backgroundColor: isEarned ? AppColors.accentGold : nb.surfaceAlt,
              iconColor: isEarned ? AppColors.onBrightInk : nb.mutedInk,
              size: 48,
              iconSize: 22,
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
                          title.name,
                          style: TextStyle(
                            color: nb.ink,
                            fontWeight: FontWeight.w900,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      if (isActive) ...[
                        const SizedBox(width: 6),
                        const NeoPill(
                          label: 'ATIVO',
                          backgroundColor: AppColors.accentGold,
                          textColor: AppColors.onBrightInk,
                          padding:
                              EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          fontSize: 9.5,
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    title.description,
                    style: TextStyle(color: nb.mutedInk, fontSize: 12),
                  ),
                  const SizedBox(height: 6),
                  _buildConditionChip(context, title),
                ],
              ),
            ),
            const SizedBox(width: 10),
            if (isEarned && onEquip != null)
              NeoButton(
                label: isActive ? 'Equipado' : 'Equipar',
                onPressed: isActive ? null : onEquip,
                variant:
                    isActive ? NeoButtonVariant.surface : NeoButtonVariant.gold,
                height: 38,
                fontSize: 12,
                padding: const EdgeInsets.symmetric(horizontal: 12),
              )
            else if (!isEarned)
              NeoIconTile(
                icon: Icons.lock_rounded,
                backgroundColor: nb.surfaceAlt,
                iconColor: nb.mutedInk,
                size: 38,
                iconSize: 18,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildConditionChip(BuildContext context, TitleModel title) {
    final nb = context.nb;
    final condMap = {
      'GAMES_PLAYED': (
        'Jogar ${title.conditionValue}x',
        Icons.sports_esports_rounded
      ),
      'WINS': ('Vencer ${title.conditionValue}x', Icons.emoji_events_rounded),
      'LEVEL': ('Nível ${title.conditionValue}', Icons.trending_up_rounded),
    };
    final cond = condMap[title.conditionType];
    if (cond == null) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: nb.surfaceAlt,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: nb.divider, width: 1.2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(cond.$2, size: 11, color: nb.mutedInk),
          const SizedBox(width: 4),
          Text(
            cond.$1,
            style: TextStyle(
              color: nb.mutedInk,
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
//  Shimmer Card (estado de carregamento)
// ============================================================
class _ShimmerCard extends StatefulWidget {
  const _ShimmerCard();

  @override
  State<_ShimmerCard> createState() => _ShimmerCardState();
}

class _ShimmerCardState extends State<_ShimmerCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1100))
      ..repeat(reverse: true);
    _anim = CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    return AnimatedBuilder(
      animation: _anim,
      builder: (_, __) {
        final fill = Color.lerp(nb.surface, nb.surfaceAlt, _anim.value)!;
        final blockColor = nb.divider.withValues(alpha: 0.35 + _anim.value * 0.3);
        return Container(
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: nb.border, width: 2),
            boxShadow: nb.cardShadow(),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: blockColor,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(14),
                      topRight: Radius.circular(14),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 12,
                      width: 100,
                      decoration: BoxDecoration(
                        color: blockColor,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      height: 10,
                      width: 70,
                      decoration: BoxDecoration(
                        color: blockColor,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      height: 32,
                      decoration: BoxDecoration(
                        color: blockColor,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ============================================================
//  Painter de padrão geométrico para os banners
// ============================================================
class _GeometricPatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.08)
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;

    for (double i = -size.height; i < size.width + size.height; i += 20) {
      canvas.drawLine(
        Offset(i, 0),
        Offset(i + size.height, size.height),
        paint,
      );
    }

    final circlePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.06)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(
      Offset(size.width / 2, size.height / 2),
      size.height * 0.55,
      circlePaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ============================================================
//  Card de Avatar
// ============================================================
class _AvatarCard extends StatefulWidget {
  final StoreItem item;
  final bool isPurchased;
  final StoreProvider store;
  final Future<void> Function() onBuy;
  final VoidCallback onEquip;

  const _AvatarCard({
    required this.item,
    required this.isPurchased,
    required this.store,
    required this.onBuy,
    required this.onEquip,
  });

  @override
  State<_AvatarCard> createState() => _AvatarCardState();
}

class _AvatarCardState extends State<_AvatarCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _anim;
  late Animation<double> _scale;
  bool _isBuying = false;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 120));
    _scale = Tween(begin: 1.0, end: 0.96)
        .animate(CurvedAnimation(parent: _anim, curve: Curves.easeInOut));
  }

  Future<void> _buy() async {
    if (_isBuying) return;
    setState(() => _isBuying = true);
    await widget.onBuy();
    if (mounted) setState(() => _isBuying = false);
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    final authProvider = context.watch<AuthProvider>();
    final isActive = authProvider.currentUser?.activeAvatarId == widget.item.id;
    final colorPair = CosmeticsConfig.getAvatarColors(widget.item.id);

    return GestureDetector(
      onTapDown: (_) => _anim.forward(),
      onTapUp: (_) => _anim.reverse(),
      onTapCancel: () => _anim.reverse(),
      child: ScaleTransition(
        scale: _scale,
        child: NeoCard(
          padding: const EdgeInsets.fromLTRB(10, 14, 10, 10),
          backgroundColor: nb.surface,
          borderColor: isActive ? AppColors.accentMint : nb.border,
          borderWidth: isActive ? 2.5 : 2,
          shadowColor: isActive ? AppColors.accentMint : null,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                alignment: Alignment.topRight,
                children: [
                  Container(
                    width: 78,
                    height: 78,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isActive ? colorPair[0] : nb.border,
                        width: 2.5,
                      ),
                    ),
                    child: CosmeticAvatar(
                      radius: 38,
                      avatarUrl: ApiConfig.resolveAssetUrl(widget.item.value),
                      username: authProvider.currentUser?.username ?? '?',
                      activeAvatarId: widget.item.id,
                      isVip: false, // Preview limpo sem badge VIP gigante
                    ),
                  ),
                  if (isActive)
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: AppColors.accentMint,
                        shape: BoxShape.circle,
                        border: Border.all(color: nb.border, width: 1.5),
                      ),
                      child: const Icon(
                        Icons.check_rounded,
                        color: AppColors.onBrightInk,
                        size: 12,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                widget.item.name,
                style: TextStyle(
                  color: nb.ink,
                  fontWeight: FontWeight.w900,
                  fontSize: 13,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 2),
              Text(
                widget.item.description,
                style: TextStyle(color: nb.mutedInk, fontSize: 10.5),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: _StoreActionButton(
                  item: widget.item,
                  isPurchased: widget.isPurchased,
                  isActive: isActive,
                  isBuying: _isBuying,
                  onEquip: widget.onEquip,
                  onBuy: _buy,
                  equipColor: AppColors.accentMint,
                  compact: true,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
//  Card de Moldura (Frame)
// ============================================================
class _FrameCard extends StatefulWidget {
  final StoreItem item;
  final bool isPurchased;
  final StoreProvider store;
  final Future<void> Function() onBuy;
  final VoidCallback onEquip;

  const _FrameCard({
    required this.item,
    required this.isPurchased,
    required this.store,
    required this.onBuy,
    required this.onEquip,
  });

  @override
  State<_FrameCard> createState() => _FrameCardState();
}

class _FrameCardState extends State<_FrameCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _anim;
  late Animation<double> _scale;
  bool _isBuying = false;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 120));
    _scale = Tween(begin: 1.0, end: 0.96)
        .animate(CurvedAnimation(parent: _anim, curve: Curves.easeInOut));
  }

  Future<void> _buy() async {
    if (_isBuying) return;
    setState(() => _isBuying = true);
    await widget.onBuy();
    if (mounted) setState(() => _isBuying = false);
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    final authProvider = context.watch<AuthProvider>();
    final isActive = authProvider.currentUser?.activeFrameId == widget.item.id;
    final colorPair =
        CosmeticsConfig.getFrameColors(widget.item.id) ?? [nb.ink, nb.border];

    return GestureDetector(
      onTapDown: (_) => _anim.forward(),
      onTapUp: (_) => _anim.reverse(),
      onTapCancel: () => _anim.reverse(),
      child: ScaleTransition(
        scale: _scale,
        child: NeoCard(
          padding: const EdgeInsets.fromLTRB(10, 14, 10, 10),
          backgroundColor: nb.surface,
          borderColor: isActive ? AppColors.accentCoral : nb.border,
          borderWidth: isActive ? 2.5 : 2,
          shadowColor: isActive ? AppColors.accentCoral : null,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                alignment: Alignment.topRight,
                children: [
                  Container(
                    width: 78,
                    height: 78,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isActive ? colorPair[0] : nb.border,
                        width: 2,
                      ),
                    ),
                    child: CosmeticAvatar(
                      radius: 38,
                      avatarUrl: authProvider.currentUser?.avatar,
                      username: authProvider.currentUser?.username ?? '?',
                      activeFrameId: widget.item.id,
                      isVip: false, // Preview limpo da moldura
                    ),
                  ),
                  if (isActive)
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: AppColors.accentMint,
                        shape: BoxShape.circle,
                        border: Border.all(color: nb.border, width: 1.5),
                      ),
                      child: const Icon(
                        Icons.check_rounded,
                        color: AppColors.onBrightInk,
                        size: 12,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                widget.item.name,
                style: TextStyle(
                  color: nb.ink,
                  fontWeight: FontWeight.w900,
                  fontSize: 13,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 2),
              Text(
                widget.item.description,
                style: TextStyle(color: nb.mutedInk, fontSize: 10.5),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: _StoreActionButton(
                  item: widget.item,
                  isPurchased: widget.isPurchased,
                  isActive: isActive,
                  isBuying: _isBuying,
                  onEquip: widget.onEquip,
                  onBuy: _buy,
                  equipColor: AppColors.accentCoral,
                  equippedLabel: 'Equipada',
                  compact: true,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
//  Card de Extra / Consumível
// ============================================================
class _ExtraCard extends StatefulWidget {
  final StoreItem item;
  final bool isPurchased;
  final StoreProvider store;
  final Future<void> Function() onBuy;
  final VoidCallback onConsume;

  const _ExtraCard({
    required this.item,
    required this.isPurchased,
    required this.store,
    required this.onBuy,
    required this.onConsume,
  });

  @override
  State<_ExtraCard> createState() => _ExtraCardState();
}

class _ExtraCardState extends State<_ExtraCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _anim;
  late Animation<double> _scale;
  bool _isBuying = false;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 120));
    _scale = Tween(begin: 1.0, end: 0.97)
        .animate(CurvedAnimation(parent: _anim, curve: Curves.easeInOut));
  }

  Future<void> _buy() async {
    if (_isBuying) return;
    setState(() => _isBuying = true);
    await widget.onBuy();
    if (mounted) setState(() => _isBuying = false);
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    final isEnergyRefill = widget.item.type == 'ENERGY_REFILL';
    final iconData =
        isEnergyRefill ? Icons.bolt_rounded : Icons.auto_awesome_rounded;
    final accent =
        isEnergyRefill ? AppColors.accentMint : AppColors.accentGold;
    final label = isEnergyRefill ? 'Recarga de Energia' : 'XP Boost';
    final description = isEnergyRefill
        ? 'Restaura sua energia para 100 instantaneamente.'
        : 'Dobra o XP ganho na próxima partida.';

    return GestureDetector(
      onTapDown: (_) => _anim.forward(),
      onTapUp: (_) => _anim.reverse(),
      onTapCancel: () => _anim.reverse(),
      child: ScaleTransition(
        scale: _scale,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: NeoCard(
            padding: const EdgeInsets.all(14),
            backgroundColor: nb.surface,
            borderColor: widget.isPurchased ? accent : nb.border,
            borderWidth: widget.isPurchased ? 2.5 : 2,
            shadowColor: widget.isPurchased ? accent : null,
            child: Row(
              children: [
                NeoIconTile(
                  icon: iconData,
                  backgroundColor: accent,
                  iconColor: AppColors.onBrightInk,
                  size: 58,
                  iconSize: 28,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              widget.item.name.isNotEmpty
                                  ? widget.item.name
                                  : label,
                              style: TextStyle(
                                color: nb.ink,
                                fontWeight: FontWeight.w900,
                                fontSize: 15,
                              ),
                            ),
                          ),
                          if (widget.isPurchased) ...[
                            const SizedBox(width: 8),
                            NeoPill(
                              label: 'NO INVENTÁRIO',
                              backgroundColor: accent,
                              textColor: AppColors.onBrightInk,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 7, vertical: 2),
                              fontSize: 9,
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        widget.item.description.isNotEmpty
                            ? widget.item.description
                            : description,
                        style: TextStyle(color: nb.mutedInk, fontSize: 12),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: _StoreActionButton(
                          item: widget.item,
                          isPurchased: widget.isPurchased,
                          isBuying: _isBuying,
                          onBuy: _buy,
                          onConsume: widget.onConsume,
                          consumeColor: accent,
                          consumeIcon: iconData,
                          consumeLabel:
                              isEnergyRefill ? 'Usar Agora' : 'Ativar Boost',
                          showCurrencyWord: true,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
