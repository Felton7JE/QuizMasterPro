import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:quizmaster_pro/widgets/core/loading_logo.dart';
import '../../config/api_config.dart';
import '../../models/friend_model.dart';
import '../../models/store_item.dart';
import '../../models/user_model.dart';
import '../../providers/core/auth_provider.dart';
import '../../providers/economy/store_provider.dart';
import '../../providers/social/friendship_provider.dart';
import '../../services/api_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/neo_brutal_theme.dart';
import '../../utils/format_utils.dart';
import '../../utils/responsive_utils.dart';
import '../../utils/snackbar_utils.dart';
import '../../widgets/core/app_bottom_nav_bar.dart';
import '../../widgets/economy/vip_badge_widget.dart';
import '../../widgets/neo/neo_widgets.dart';
import '../../widgets/profile/cosmetic_avatar.dart';
import '../social/widgets/friend_profile_modal.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String _selectedInventoryTab = 'Títulos';
  Future<Map<String, dynamic>?>? _statsFuture;
  Future<List<Map<String, dynamic>>>? _historyFuture;
  int _historyLimit = 5;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<AuthProvider>().refreshUser();
      context.read<StoreProvider>().loadAllData();
      setState(() {
        _statsFuture = context.read<AuthProvider>().getUserStats();
        _historyFuture = context.read<AuthProvider>().getUserHistory();
      });
    });
  }

  IconData _getItemIcon(String type) {
    switch (type) {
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
      case 'TITLE':
        return Icons.workspace_premium_rounded;
      default:
        return Icons.star_rounded;
    }
  }

  Future<bool> _confirmUnequip(String itemName) async {
    final nb = context.nb;
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: nb.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: nb.border, width: 2.2),
            boxShadow: nb.cardShadow(),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const NeoIconTile(
                icon: Icons.remove_circle_outline_rounded,
                backgroundColor: AppColors.error,
                iconColor: Colors.white,
                size: 58,
                iconSize: 30,
              ),
              const SizedBox(height: 18),
              Text(
                'Desequipar item?',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: nb.ink,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Você deseja remover "$itemName" do seu perfil?',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: nb.mutedInk,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 22),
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
                      label: 'Desequipar',
                      variant: NeoButtonVariant.danger,
                      fullWidth: true,
                      onPressed: () => Navigator.of(ctx).pop(true),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    return confirmed ?? false;
  }

  Future<bool> _confirmEquip(
      String itemName, String type, String? value) async {
    final nb = context.nb;
    final resolvedUrl = (value != null && value.isNotEmpty)
        ? ApiConfig.resolveAssetUrl(value)
        : null;
    final isAvatar = type == 'AVATAR';

    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: nb.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: nb.border, width: 2.2),
            boxShadow: nb.cardShadow(),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 84,
                height: 84,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.accentPink,
                  border: Border.all(color: nb.border, width: 2.2),
                  boxShadow: nb.pillShadow(),
                ),
                child: isAvatar && resolvedUrl != null
                    ? ClipOval(
                        child: CachedNetworkImage(
                          imageUrl: resolvedUrl,
                          fit: BoxFit.cover,
                          httpHeaders: ApiService.token != null
                              ? {'Authorization': 'Bearer ${ApiService.token}'}
                              : null,
                          errorWidget: (context, url, error) => Icon(
                            _getItemIcon(type),
                            size: 40,
                            color: Colors.white,
                          ),
                          placeholder: (context, url) => const Center(
                            child: SizedBox(
                              width: 32,
                              height: 32,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      )
                    : Icon(_getItemIcon(type), size: 40, color: Colors.white),
              ),
              const SizedBox(height: 16),
              NeoPill(
                label: 'EQUIPAR ITEM',
                backgroundColor: nb.pillPink,
                textColor: nb.ink,
              ),
              const SizedBox(height: 10),
              Text(
                itemName,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: nb.ink,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Deseja equipar este item?',
                style: TextStyle(
                  color: nb.mutedInk,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 22),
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
                      label: 'Equipar',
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
      ),
    );
    return confirmed ?? false;
  }

  Future<void> _handleSingleSlotCosmetic({
    required StoreProvider storeProvider,
    required StoreItem item,
    required bool isEquipped,
    required String equippedMsg,
    required String unequippedMsg,
  }) async {
    if (isEquipped) {
      final confirmed = await _confirmUnequip(item.name);
      if (!confirmed || !mounted) return;
      await storeProvider.unequipItem(item.type);
      if (mounted) AppSnackBar.showInfo(context, unequippedMsg);
    } else {
      final confirmed = await _confirmEquip(item.name, item.type, item.value);
      if (!confirmed || !mounted) return;
      await storeProvider.equipItem(item);
      if (mounted) AppSnackBar.showSuccess(context, equippedMsg);
    }
  }

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    return NeoScaffold(
      bottomNavigationBar: const AppBottomNavBar(),
      appBar: NeoAppBar(
        title: 'Meu Perfil',
        actions: [
          NeoPill(
            label: 'Configurações',
            icon: Icons.settings_rounded,
            backgroundColor: nb.surface,
            iconColor: nb.ink,
            textColor: nb.ink,
            fontSize: 12,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            onTap: () => Navigator.pushNamed(context, '/settings'),
          ),
        ],
      ),
      body: Consumer2<AuthProvider, StoreProvider>(
        builder: (context, authProvider, storeProvider, child) {
          final user = authProvider.currentUser;

          if (authProvider.isLoading) {
            return const Center(child: LoadingLogo(size: 60));
          }

          if (user == null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: NeoCard(
                  padding: const EdgeInsets.all(28),
                  backgroundColor: nb.surface,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      NeoIconTile(
                        icon: Icons.person_off_rounded,
                        backgroundColor: nb.surfaceAlt,
                        iconColor: nb.mutedInk,
                        size: 60,
                        iconSize: 30,
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Você precisa estar logado',
                        style: TextStyle(
                          color: nb.ink,
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 18),
                      NeoButton(
                        label: 'Fazer Login',
                        variant: NeoButtonVariant.primary,
                        onPressed: () => Navigator.pushNamed(context, '/login'),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }

          String activeTitleLabel = 'Novato';
          bool titleFound = false;
          if (user.activeTitleId != null) {
            try {
              final allTitles = [
                ...storeProvider.availableTitles,
                ...storeProvider.earnedTitles,
              ];
              final activeTitle =
                  allTitles.firstWhere((t) => t.id == user.activeTitleId);
              activeTitleLabel = activeTitle.name;
              titleFound = true;
            } catch (_) {}
          }

          if (!titleFound) {
            if (storeProvider.earnedTitles.isNotEmpty) {
              activeTitleLabel = storeProvider.earnedTitles.first.name;
            } else {
              activeTitleLabel = 'Jogador ${user.level}';
            }
          }

          return SingleChildScrollView(
            padding: EdgeInsets.all(context.isSmallScreen ? 16 : 24),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 860),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    _buildHeader(context, user, activeTitleLabel),
                    const SizedBox(height: 24),
                    FutureBuilder<Map<String, dynamic>?>(
                      future: _statsFuture,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const Padding(
                            padding: EdgeInsets.symmetric(vertical: 20),
                            child: Center(child: LoadingLogo(size: 48)),
                          );
                        }
                        return _buildStatsGrid(context, user, snapshot.data);
                      },
                    ),
                    const SizedBox(height: 28),
                    _buildInventoryTabs(context),
                    const SizedBox(height: 14),
                    _buildInventorySection(context, storeProvider),
                    const SizedBox(height: 28),
                    _buildHistorySection(context, authProvider),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeader(
      BuildContext context, UserModel user, String activeTitle) {
    final nb = context.nb;
    final storeProvider = context.read<StoreProvider>();
    final bannerUrl = storeProvider.getBannerUrl(user.activeBannerId);
    final resolvedBanner = ApiConfig.resolveAssetUrl(bannerUrl);
    final hasBanner = resolvedBanner != null;
    final displayName = FormatUtils.formatPublicUsername(user.username);

    return Column(
      children: [
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: nb.heroBg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: nb.border, width: 2.2),
            boxShadow: nb.cardShadow(),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (hasBanner)
                  Positioned.fill(
                    child: CachedNetworkImage(
                      imageUrl: resolvedBanner,
                      httpHeaders: ApiService.token != null
                          ? {'Authorization': 'Bearer ${ApiService.token}'}
                          : null,
                      fit: BoxFit.cover,
                      color: Colors.black.withValues(alpha: 0.55),
                      colorBlendMode: BlendMode.darken,
                      errorWidget: (_, __, ___) => const SizedBox.shrink(),
                    ),
                  ),
                if (user.isVip)
                  const Positioned(
                    top: 12,
                    right: 12,
                    child: NeoPill(
                      label: 'VIP',
                      icon: Icons.workspace_premium_rounded,
                      backgroundColor: AppColors.accentGold,
                      textColor: AppColors.onBrightInk,
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 30,
                    horizontal: 20,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Hero(
                        tag: 'profile_avatar',
                        child: Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: nb.border, width: 2.5),
                            boxShadow: nb.cardShadow(),
                          ),
                          child: CosmeticAvatar(
                            radius: context.isSmallScreen ? 46 : 60,
                            avatarUrl: user.avatar,
                            username: displayName,
                            activeAvatarId: user.activeAvatarId,
                            activeFrameId: user.activeFrameId,
                            isVip: false,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      VipUsernameText(
                        username: displayName,
                        isVip: user.isVip,
                        showBadge: false,
                        style: TextStyle(
                          fontSize: context.isSmallScreen ? 23 : 28,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          letterSpacing: -0.4,
                        ),
                      ),
                      const SizedBox(height: 8),
                      NeoPill(
                        label: activeTitle,
                        icon: Icons.military_tech_rounded,
                        backgroundColor: AppColors.accentPink,
                        textColor: Colors.white,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        _buildLevelBar(context, user),
      ],
    );
  }

  Widget _buildLevelBar(BuildContext context, UserModel user) {
    final nb = context.nb;
    final progress = (user.xp % 1000) / 1000.0;

    return NeoCard(
      padding: const EdgeInsets.all(16),
      backgroundColor: nb.surface,
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              NeoPill(
                label: 'Nível ${user.level}',
                icon: Icons.bolt_rounded,
                backgroundColor: AppColors.accentGold,
                textColor: AppColors.onBrightInk,
                tabularNumbers: true,
              ),
              Text(
                '${user.xp} XP Totais',
                style: TextStyle(
                  color: nb.ink,
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              NeoPill(
                label: 'Nível ${user.level + 1}',
                backgroundColor: nb.surfaceAlt,
                textColor: nb.mutedInk,
                tabularNumbers: true,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            height: 14,
            decoration: BoxDecoration(
              color: nb.surfaceAlt,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: nb.border, width: 1.6),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 14,
                backgroundColor: Colors.transparent,
                valueColor:
                    const AlwaysStoppedAnimation<Color>(AppColors.accentPink),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsGrid(
    BuildContext context,
    UserModel user,
    Map<String, dynamic>? extraStats,
  ) {
    return Column(
      children: [
        _buildStatsDropdown(
          context,
          title: 'Estatísticas Globais',
          icon: Icons.public_rounded,
          accent: AppColors.accentPink,
          initiallyExpanded: true,
          children: [
            _buildStatCard(context, 'Partidas', '${user.gamesPlayed}',
                Icons.sports_esports_rounded, AppColors.accentSky),
            _buildStatCard(context, 'Vitórias', '${user.gamesWon}',
                Icons.emoji_events_rounded, AppColors.accentGold),
            _buildStatCard(
                context,
                'Precisão',
                '${user.accuracy.toStringAsFixed(1)}%',
                Icons.track_changes_rounded,
                AppColors.accentMint),
            _buildStatCard(context, 'Ofensiva', '${user.currentStreak}',
                Icons.local_fire_department_rounded, AppColors.accentCoral),
            _buildStatCard(context, 'Pontos', '${user.totalPoints}',
                Icons.stars_rounded, AppColors.accentPink),
            _buildStatCard(context, 'Liga', user.currentLeague,
                Icons.shield_rounded, AppColors.accentLime),
          ],
        ),
        if (extraStats != null) ...[
          const SizedBox(height: 12),
          _buildStatsDropdown(
            context,
            title: 'Recordes - Modo Livre',
            icon: Icons.emoji_events_rounded,
            accent: AppColors.accentMint,
            children: [
              _buildStatCard(
                  context,
                  'Sobrevivência',
                  '${extraStats['survivalHighScore'] ?? 0}',
                  Icons.shield_rounded,
                  AppColors.accentMint),
              _buildStatCard(
                  context,
                  'Ofensiva',
                  '${extraStats['survivalBestStreak'] ?? 0}',
                  Icons.local_fire_department_rounded,
                  AppColors.accentCoral),
              _buildStatCard(
                  context,
                  'Contra o Tempo',
                  '${extraStats['timeAttackHighScore'] ?? 0}',
                  Icons.timer_rounded,
                  AppColors.accentSky),
            ],
          ),
          const SizedBox(height: 12),
          _buildStatsDropdown(
            context,
            title: 'Temporada Atual',
            icon: Icons.calendar_month_rounded,
            accent: AppColors.accentGold,
            children: [
              _buildStatCard(
                  context,
                  'Nível',
                  '${extraStats['seasonLevel'] ?? 1}',
                  Icons.star_rounded,
                  AppColors.accentGold),
              _buildStatCard(
                  context,
                  'Pontos',
                  '${extraStats['seasonPoints'] ?? 0}',
                  Icons.stars_rounded,
                  AppColors.accentPink),
              _buildStatCard(
                  context,
                  'Premium',
                  (extraStats['hasPremiumPass'] == true) ? 'Ativo' : 'Não',
                  Icons.workspace_premium_rounded,
                  AppColors.accentCoral),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildStatsDropdown(
    BuildContext context, {
    required String title,
    required IconData icon,
    required Color accent,
    required List<Widget> children,
    bool initiallyExpanded = false,
  }) {
    final nb = context.nb;
    return Container(
      decoration: BoxDecoration(
        color: nb.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: nb.border, width: 2),
        boxShadow: nb.cardShadow(),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: initiallyExpanded,
          leading: NeoIconTile(
            icon: icon,
            backgroundColor: accent,
            size: 36,
            iconSize: 18,
          ),
          title: Text(
            title,
            style: TextStyle(
              fontSize: 16.5,
              fontWeight: FontWeight.w900,
              color: nb.ink,
            ),
          ),
          iconColor: nb.ink,
          collapsedIconColor: nb.mutedInk,
          childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
          children: [
            GridView.count(
              crossAxisCount: context.isVerySmallScreen ? 2 : 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              mainAxisExtent: (116 *
                      MediaQuery.textScalerOf(context)
                          .scale(1.0)
                          .clamp(1.0, 1.4))
                  .ceilToDouble(),
              children: children,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard(
    BuildContext context,
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    final nb = context.nb;
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: nb.surfaceAlt,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: nb.border, width: 1.6),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          NeoIconTile(
            icon: icon,
            backgroundColor: color,
            size: 34,
            iconSize: 18,
          ),
          const SizedBox(height: 6),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: nb.ink,
              fontWeight: FontWeight.w900,
              fontSize: 16,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: nb.mutedInk,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInventoryTabs(BuildContext context) {
    final nb = context.nb;
    const tabs = [
      'Banners',
      'Avatares',
      'Molduras',
      'Frases',
      'Emojis',
      'Extras',
      'Títulos',
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: tabs.map((tab) {
          final isSelected = _selectedInventoryTab == tab;
          return Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: Semantics(
              button: true,
              selected: isSelected,
              label: tab,
              onTap: () => setState(() => _selectedInventoryTab = tab),
              child: ExcludeSemantics(
                child: GestureDetector(
                  onTap: () => setState(() => _selectedInventoryTab = tab),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: isSelected ? AppColors.accentPink : nb.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: nb.border,
                        width: isSelected ? 2 : 1.5,
                      ),
                      boxShadow: isSelected ? nb.pillShadow() : null,
                    ),
                    child: Text(
                      tab,
                      style: TextStyle(
                        color: isSelected ? Colors.white : nb.ink,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildInventorySection(
    BuildContext context,
    StoreProvider storeProvider,
  ) {
    final nb = context.nb;
    Widget content = const SizedBox();
    String categoryTitle = '';

    final user = context.read<AuthProvider>().currentUser;
    if (user == null) return const SizedBox();

    if (_selectedInventoryTab == 'Títulos') {
      final titles = storeProvider.earnedTitles;
      categoryTitle = 'Títulos (${titles.length})';
      content = titles.isEmpty
          ? Text('Nenhum item',
              style: TextStyle(color: nb.mutedInk, fontSize: 13.5))
          : SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: titles.map((t) {
                  final isEquipped = user.activeTitleId == t.id;
                  Future<void> handleTap() async {
                    if (isEquipped) {
                      final confirmed = await _confirmUnequip(t.name);
                      if (!confirmed || !context.mounted) return;
                      await storeProvider.unequipTitle();
                      if (context.mounted) {
                        AppSnackBar.showInfo(context, 'Título desequipado!');
                      }
                    } else {
                      final confirmed =
                          await _confirmEquip(t.name, 'TITLE', null);
                      if (!confirmed || !context.mounted) return;
                      await storeProvider.equipTitle(t);
                      if (context.mounted) {
                        AppSnackBar.showSuccess(context, 'Título equipado!');
                      }
                    }
                  }

                  return Semantics(
                    button: true,
                    selected: isEquipped,
                    label:
                        '${t.name}${isEquipped ? ', equipado, tocar para desequipar' : ', tocar para equipar'}',
                    onTap: handleTap,
                    child: ExcludeSemantics(
                      child: GestureDetector(
                        onTap: handleTap,
                        child: _buildTextChip(context, t.name,
                            isEquipped: isEquipped),
                      ),
                    ),
                  );
                }).toList(),
              ),
            );
    } else if (_selectedInventoryTab == 'Banners') {
      final banners = storeProvider.purchasedItems
          .where((i) => i.type == 'BANNER')
          .toList();
      categoryTitle = 'Banners (${banners.length})';
      content = banners.isEmpty
          ? Text('Nenhum item',
              style: TextStyle(color: nb.mutedInk, fontSize: 13.5))
          : SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: banners.map((banner) {
                  final isEquipped = user.activeBannerId == banner.id;
                  void handleTap() => _handleSingleSlotCosmetic(
                        storeProvider: storeProvider,
                        item: banner,
                        isEquipped: isEquipped,
                        equippedMsg: 'Banner equipado!',
                        unequippedMsg: 'Banner desequipado!',
                      );
                  return Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: Semantics(
                      button: true,
                      selected: isEquipped,
                      label:
                          'Banner ${banner.name}${isEquipped ? ', equipado, tocar para desequipar' : ', tocar para equipar'}',
                      onTap: handleTap,
                      child: ExcludeSemantics(
                        child: GestureDetector(
                          onTap: handleTap,
                          child: SizedBox(
                            width: 240,
                            height: 86,
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: isEquipped
                                      ? AppColors.accentMint
                                      : nb.border,
                                  width: isEquipped ? 2.5 : 1.8,
                                ),
                                boxShadow: nb.pillShadow(),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    CachedNetworkImage(
                                      imageUrl: ApiConfig.resolveAssetUrl(
                                              banner.value) ??
                                          '',
                                      fit: BoxFit.cover,
                                      httpHeaders: ApiService.token != null
                                          ? {
                                              'Authorization':
                                                  'Bearer ${ApiService.token}'
                                            }
                                          : null,
                                      errorWidget: (_, __, ___) => Container(
                                        color: nb.surfaceAlt,
                                        child: Center(
                                          child: Icon(
                                            Icons.broken_image_rounded,
                                            color: nb.mutedInk,
                                            size: 36,
                                          ),
                                        ),
                                      ),
                                      placeholder: (_, __) => const Center(
                                        child: CircularProgressIndicator(
                                            strokeWidth: 2),
                                      ),
                                    ),
                                    Positioned(
                                      bottom: 0,
                                      left: 0,
                                      right: 0,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 8, vertical: 5),
                                        color:
                                            Colors.black.withValues(alpha: 0.68),
                                        child: Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                banner.name,
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                                maxLines: 1,
                                                overflow:
                                                    TextOverflow.ellipsis,
                                              ),
                                            ),
                                            if (isEquipped)
                                              const Icon(
                                                Icons.check_circle_rounded,
                                                color: AppColors.accentMint,
                                                size: 16,
                                              ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            );
    } else if (_selectedInventoryTab == 'Avatares') {
      final avatars = storeProvider.purchasedItems
          .where((i) => i.type == 'AVATAR')
          .toList();
      categoryTitle = 'Avatares (${avatars.length})';
      content = avatars.isEmpty
          ? Text('Nenhum item',
              style: TextStyle(color: nb.mutedInk, fontSize: 13.5))
          : SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Wrap(
                spacing: 14,
                runSpacing: 14,
                children: avatars.map((a) {
                  final isEquipped = user.activeAvatarId == a.id;
                  void handleTap() => _handleSingleSlotCosmetic(
                        storeProvider: storeProvider,
                        item: a,
                        isEquipped: isEquipped,
                        equippedMsg: 'Avatar equipado!',
                        unequippedMsg: 'Avatar desequipado!',
                      );
                  return Semantics(
                    button: true,
                    selected: isEquipped,
                    label:
                        'Avatar ${a.name}${isEquipped ? ', equipado, tocar para desequipar' : ', tocar para equipar'}',
                    onTap: handleTap,
                    child: ExcludeSemantics(
                      child: GestureDetector(
                        onTap: handleTap,
                        child: SizedBox(
                          width: 82,
                          child: Column(
                            children: [
                              Stack(
                                alignment: Alignment.bottomRight,
                                children: [
                                  Container(
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: isEquipped
                                            ? AppColors.accentMint
                                            : nb.border,
                                        width: isEquipped ? 2.5 : 1.8,
                                      ),
                                    ),
                                    child: CosmeticAvatar(
                                      radius: 30,
                                      avatarUrl:
                                          a.value.isNotEmpty ? a.value : null,
                                      username: user.username,
                                      activeAvatarId: a.id,
                                      isVip: false,
                                    ),
                                  ),
                                  if (isEquipped)
                                    Container(
                                      padding: const EdgeInsets.all(2),
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: AppColors.accentMint,
                                        border: Border.all(
                                            color: nb.border, width: 1.5),
                                      ),
                                      child: const Icon(
                                        Icons.check_rounded,
                                        color: AppColors.onBrightInk,
                                        size: 12,
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                a.name,
                                style: TextStyle(
                                  color: isEquipped
                                      ? AppColors.accentPink
                                      : nb.ink,
                                  fontSize: 11,
                                  fontWeight: isEquipped
                                      ? FontWeight.w900
                                      : FontWeight.w700,
                                ),
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            );
    } else if (_selectedInventoryTab == 'Molduras') {
      final frames = storeProvider.purchasedItems
          .where((i) => i.type == 'PROFILE_FRAME')
          .toList();
      categoryTitle = 'Molduras (${frames.length})';
      content = frames.isEmpty
          ? Text('Nenhum item',
              style: TextStyle(color: nb.mutedInk, fontSize: 13.5))
          : SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Wrap(
                spacing: 14,
                runSpacing: 14,
                children: frames.map((f) {
                  final isEquipped = user.activeFrameId == f.id;
                  void handleTap() => _handleSingleSlotCosmetic(
                        storeProvider: storeProvider,
                        item: f,
                        isEquipped: isEquipped,
                        equippedMsg: 'Moldura equipada!',
                        unequippedMsg: 'Moldura desequipada!',
                      );
                  return Semantics(
                    button: true,
                    selected: isEquipped,
                    label:
                        'Moldura ${f.name}${isEquipped ? ', equipada, tocar para desequipar' : ', tocar para equipar'}',
                    onTap: handleTap,
                    child: ExcludeSemantics(
                      child: GestureDetector(
                        onTap: handleTap,
                        child: SizedBox(
                          width: 82,
                          child: Column(
                            children: [
                              Stack(
                                alignment: Alignment.bottomRight,
                                children: [
                                  CosmeticAvatar(
                                    radius: 30,
                                    avatarUrl: user.avatar,
                                    username: user.username,
                                    activeFrameId: f.id,
                                    isVip: false,
                                  ),
                                  if (isEquipped)
                                    Container(
                                      padding: const EdgeInsets.all(2),
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: AppColors.accentMint,
                                        border: Border.all(
                                            color: nb.border, width: 1.5),
                                      ),
                                      child: const Icon(
                                        Icons.check_rounded,
                                        color: AppColors.onBrightInk,
                                        size: 12,
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                f.name,
                                style: TextStyle(
                                  color: isEquipped
                                      ? AppColors.accentPink
                                      : nb.ink,
                                  fontSize: 11,
                                  fontWeight: isEquipped
                                      ? FontWeight.w900
                                      : FontWeight.w700,
                                ),
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            );
    } else if (_selectedInventoryTab == 'Frases') {
      final phrases = storeProvider.purchasedItems
          .where((i) => i.type == 'TEXT_PHRASE')
          .toList();
      final equippedPhrases = storeProvider.equippedPhrases;
      categoryTitle =
          'Frases (${phrases.length}) • Equipadas: ${equippedPhrases.length}/5';
      content = phrases.isEmpty
          ? Text('Nenhuma frase desbloqueada ainda. Compra na Loja!',
              style: TextStyle(color: nb.mutedInk, fontSize: 13.5))
          : SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: phrases.map((p) {
                  final isEquipped = storeProvider.isItemEquipped(p.id);
                  Future<void> handleTap() async {
                    if (isEquipped) {
                      final confirmed = await _confirmUnequip(p.name);
                      if (!confirmed || !context.mounted) return;
                      await storeProvider.unequipSpecificItem(p);
                      if (context.mounted) {
                        AppSnackBar.showInfo(context, 'Frase desequipada!');
                      }
                    } else {
                      if (equippedPhrases.length >= 5) {
                        AppSnackBar.showWarning(
                          context,
                          'Limite de 5 frases equipadas atingido! Desequipa uma primeiro.',
                        );
                        return;
                      }
                      final confirmed =
                          await _confirmEquip(p.name, p.type, p.value);
                      if (!confirmed || !context.mounted) return;
                      final ok = await storeProvider.equipItem(p);
                      if (context.mounted) {
                        if (ok) {
                          AppSnackBar.showSuccess(context,
                              'Frase equipada! (${equippedPhrases.length + 1}/5)');
                        } else if (storeProvider.error != null) {
                          AppSnackBar.showError(
                              context, storeProvider.error!);
                        }
                      }
                    }
                  }

                  return Semantics(
                    button: true,
                    selected: isEquipped,
                    label:
                        'Frase ${p.value}${isEquipped ? ', equipada, tocar para desequipar' : ', tocar para equipar'}',
                    onTap: handleTap,
                    child: ExcludeSemantics(
                      child: GestureDetector(
                        onTap: handleTap,
                        child: _buildTextChip(context, '"${p.value}"',
                            isEquipped: isEquipped),
                      ),
                    ),
                  );
                }).toList(),
              ),
            );
    } else if (_selectedInventoryTab == 'Emojis') {
      final emotes = storeProvider.purchasedItems
          .where((i) => i.type == 'EMOTE' || i.type == 'EMOJI')
          .toList();
      final equippedEmotes = storeProvider.equippedEmotes;
      categoryTitle =
          'Emojis & Reações (${emotes.length}) • Equipados: ${equippedEmotes.length}/10';
      content = emotes.isEmpty
          ? Text(
              'Nenhum emoji desbloqueado ainda. Conclua missões ou compre na Loja!',
              style: TextStyle(color: nb.mutedInk, fontSize: 13.5),
            )
          : SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Wrap(
                spacing: 10,
                runSpacing: 10,
                children: emotes.map((e) {
                  final isEquipped = storeProvider.isItemEquipped(e.id);
                  Future<void> handleTap() async {
                    if (isEquipped) {
                      final confirmed = await _confirmUnequip(e.name);
                      if (!confirmed || !context.mounted) return;
                      await storeProvider.unequipSpecificItem(e);
                      if (context.mounted) {
                        AppSnackBar.showInfo(context, 'Emoji desequipado!');
                      }
                    } else {
                      if (equippedEmotes.length >= 10) {
                        AppSnackBar.showWarning(
                          context,
                          'Limite de 10 emojis equipados atingido! Desequipa um primeiro.',
                        );
                        return;
                      }
                      final confirmed =
                          await _confirmEquip(e.name, e.type, e.value);
                      if (!confirmed || !context.mounted) return;
                      final ok = await storeProvider.equipItem(e);
                      if (context.mounted) {
                        if (ok) {
                          AppSnackBar.showSuccess(context,
                              'Emoji equipado! (${equippedEmotes.length + 1}/10)');
                        } else if (storeProvider.error != null) {
                          AppSnackBar.showError(
                              context, storeProvider.error!);
                        }
                      }
                    }
                  }

                  return Semantics(
                    button: true,
                    selected: isEquipped,
                    label:
                        'Emoji ${e.name}${isEquipped ? ', equipado, tocar para desequipar' : ', tocar para equipar'}',
                    onTap: handleTap,
                    child: ExcludeSemantics(
                      child: GestureDetector(
                        onTap: handleTap,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color:
                            isEquipped ? AppColors.accentMint : nb.surfaceAlt,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: nb.border,
                          width: isEquipped ? 2 : 1.5,
                        ),
                        boxShadow: isEquipped ? nb.pillShadow() : null,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(e.value, style: const TextStyle(fontSize: 24)),
                          const SizedBox(width: 8),
                          Text(
                            e.name,
                            style: TextStyle(
                              color:
                                  isEquipped ? AppColors.onBrightInk : nb.ink,
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                            ),
                          ),
                          if (isEquipped) ...[
                            const SizedBox(width: 6),
                            const Icon(
                              Icons.check_circle_rounded,
                              color: AppColors.onBrightInk,
                              size: 16,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              );
                }).toList(),
              ),
            );
    } else if (_selectedInventoryTab == 'Extras') {
      final extras = storeProvider.purchasedItems
          .where((i) => ![
                'BANNER',
                'AVATAR',
                'PROFILE_FRAME',
                'TEXT_PHRASE',
                'EMOTE',
                'EMOJI'
              ].contains(i.type))
          .toList();
      categoryTitle = 'Extras (${extras.length})';
      content = extras.isEmpty
          ? Text('Nenhum item extra',
              style: TextStyle(color: nb.mutedInk, fontSize: 13.5))
          : SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: extras.map((e) {
                  return _buildTextChip(context, '${e.name} (${e.type})');
                }).toList(),
              ),
            );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Meu Inventário',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w900,
            color: nb.ink,
          ),
        ),
        const SizedBox(height: 12),
        NeoCard(
          padding: const EdgeInsets.all(16),
          backgroundColor: nb.surface,
          child: SizedBox(
            width: double.infinity,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  categoryTitle,
                  style: TextStyle(
                    color: nb.ink,
                    fontWeight: FontWeight.w900,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 14),
                content,
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTextChip(
    BuildContext context,
    String text, {
    bool isEquipped = false,
  }) {
    final nb = context.nb;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: isEquipped ? AppColors.accentMint : nb.surfaceAlt,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: nb.border,
          width: isEquipped ? 2 : 1.5,
        ),
        boxShadow: isEquipped ? nb.pillShadow() : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            text,
            style: TextStyle(
              color: isEquipped ? AppColors.onBrightInk : nb.ink,
              fontSize: 13.5,
              fontWeight: isEquipped ? FontWeight.w900 : FontWeight.w700,
            ),
          ),
          if (isEquipped) ...[
            const SizedBox(width: 6),
            const Icon(
              Icons.check_circle_rounded,
              color: AppColors.onBrightInk,
              size: 16,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildHistorySection(BuildContext context, AuthProvider authProvider) {
    final nb = context.nb;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Últimas Partidas',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w900,
            color: nb.ink,
          ),
        ),
        const SizedBox(height: 14),
        FutureBuilder<List<Map<String, dynamic>>>(
          future: _historyFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: LoadingLogo(size: 56));
            }
            if (snapshot.hasError) {
              return NeoCard(
                padding: const EdgeInsets.all(20),
                backgroundColor: nb.surface,
                child: const Center(
                  child: Text(
                    'Erro ao carregar histórico.',
                    style: TextStyle(
                      color: AppColors.error,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              );
            }
            final history = snapshot.data ?? [];
            if (history.isEmpty) {
              return NeoCard(
                padding: const EdgeInsets.all(24),
                backgroundColor: nb.surface,
                child: Center(
                  child: Text(
                    'Você ainda não jogou nenhuma partida.',
                    style: TextStyle(
                      color: nb.mutedInk,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              );
            }

            final visibleHistory = history.take(_historyLimit).toList();

            return Column(
              children: [
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: visibleHistory.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final game = visibleHistory[index];
                    final resultsList = game['results'] as List<dynamic>? ?? [];

                    final myResult = resultsList.firstWhere(
                      (r) =>
                          r['userId'].toString() ==
                          authProvider.currentUser?.id,
                      orElse: () => null,
                    );

                    if (myResult == null) return const SizedBox.shrink();

                    final gameMode = game['gameMode'] ?? 'CLASSIC';
                    final points = myResult['totalPoints'] ?? 0;
                    final correctAnswers = myResult['correctAnswers'] ?? 0;
                    final totalQuestions = myResult['totalQuestions'] ?? 0;

                    final winner = game['winner'];
                    final isWinner = winner != null &&
                        winner['userId'].toString() ==
                            authProvider.currentUser?.id;

                    IconData modeIcon;
                    Color modeColor;
                    switch (gameMode) {
                      case 'DUEL':
                        modeIcon = Icons.sports_kabaddi_rounded;
                        modeColor = AppColors.accentCoral;
                        break;
                      case 'TEAM':
                        modeIcon = Icons.groups_rounded;
                        modeColor = AppColors.accentSky;
                        break;
                      case 'KAHOOT':
                        modeIcon = Icons.school_rounded;
                        modeColor = AppColors.accentGold;
                        break;
                      default:
                        modeIcon = Icons.person_rounded;
                        modeColor = AppColors.accentMint;
                    }

                    return NeoCard(
                      padding: const EdgeInsets.all(14),
                      backgroundColor: nb.surface,
                      borderColor: isWinner ? AppColors.accentGold : nb.border,
                      borderWidth: isWinner ? 2.2 : 2,
                      onTap: () =>
                          _showGameDetailsModal(context, game, authProvider),
                      child: Row(
                        children: [
                          NeoIconTile(
                            icon: modeIcon,
                            backgroundColor: modeColor,
                            size: 44,
                            iconSize: 22,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  gameMode,
                                  style: TextStyle(
                                    color: nb.ink,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 15,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '$correctAnswers / $totalQuestions certas',
                                  style: TextStyle(
                                    color: nb.mutedInk,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '+$points Pts',
                                style: TextStyle(
                                  color: nb.ink,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 15,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures()
                                  ],
                                ),
                              ),
                              if (gameMode == 'DUEL' ||
                                  gameMode == 'TEAM' ||
                                  gameMode == 'KAHOOT') ...[
                                const SizedBox(height: 4),
                                NeoPill(
                                  label: isWinner ? 'VITÓRIA' : 'DERROTA',
                                  backgroundColor: isWinner
                                      ? AppColors.accentMint
                                      : AppColors.error,
                                  textColor: isWinner
                                      ? AppColors.onBrightInk
                                      : Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 2),
                                  fontSize: 10,
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
                if (history.length > 5 || _historyLimit > 5) ...[
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (_historyLimit > 5)
                        NeoButton(
                          label: 'Mostrar menos',
                          variant: NeoButtonVariant.surface,
                          onPressed: () {
                            setState(() {
                              _historyLimit =
                                  (_historyLimit - 5).clamp(5, history.length);
                            });
                          },
                        ),
                      if (_historyLimit > 5 && history.length > _historyLimit)
                        const SizedBox(width: 12),
                      if (history.length > _historyLimit)
                        NeoButton(
                          label: 'Mostrar mais',
                          variant: NeoButtonVariant.primary,
                          onPressed: () {
                            setState(() => _historyLimit += 5);
                          },
                        ),
                    ],
                  ),
                ],
              ],
            );
          },
        ),
      ],
    );
  }

  void _showGameDetailsModal(
    BuildContext context,
    Map<String, dynamic> game,
    AuthProvider authProvider,
  ) {
    final nb = context.nb;
    final gameMode = game['gameMode'] ?? 'Desconhecido';
    final startedAt = game['startedAt'];
    final resultsList = game['results'] as List<dynamic>? ?? [];

    resultsList.sort(
        (a, b) => (b['totalPoints'] ?? 0).compareTo(a['totalPoints'] ?? 0));

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.6,
          maxChildSize: 0.85,
          minChildSize: 0.4,
          builder: (ctx, scrollController) {
            return Container(
              decoration: BoxDecoration(
                color: nb.surface,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(24)),
                border: Border.all(color: nb.border, width: 2.2),
              ),
              child: Column(
                children: [
                  Container(
                    margin: const EdgeInsets.symmetric(vertical: 12),
                    width: 42,
                    height: 5,
                    decoration: BoxDecoration(
                      color: nb.divider,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Detalhes da Partida',
                          style: TextStyle(
                            color: nb.ink,
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        NeoIconTile(
                          icon: Icons.close_rounded,
                          semanticLabel: 'Fechar',
                          backgroundColor: nb.surfaceAlt,
                          iconColor: nb.ink,
                          size: 34,
                          iconSize: 18,
                          onTap: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      controller: scrollController,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      children: [
                        NeoCard(
                          padding: const EdgeInsets.all(14),
                          backgroundColor: nb.surfaceAlt,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.videogame_asset_rounded,
                                      color: AppColors.accentSky, size: 20),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Modo: $gameMode',
                                    style: TextStyle(
                                      color: nb.ink,
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Icon(Icons.access_time_rounded,
                                      color: nb.mutedInk, size: 18),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Início: ${startedAt != null ? _formatDateTime(startedAt) : 'Desconhecido'}',
                                    style: TextStyle(
                                      color: nb.mutedInk,
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          'Jogadores',
                          style: TextStyle(
                            color: nb.ink,
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 12),
                        ...resultsList.map((player) {
                          final isMe = player['userId'].toString() ==
                              authProvider.currentUser?.id;
                          final pts = player['totalPoints'] ?? 0;
                          final avatarUrl = player['avatar'] != null
                              ? ApiConfig.resolveAssetUrl(player['avatar'])
                              : null;
                          final correct = player['correctAnswers'] ?? 0;
                          final total = player['totalQuestions'] ?? 0;
                          final targetUsername =
                              player['username'] ?? 'Desconhecido';
                          final displayPlayer =
                              FormatUtils.formatPublicUsername(targetUsername);
                          final targetUserId = int.tryParse(
                                  player['userId']?.toString() ?? '0') ??
                              0;
                          final currentUserId = int.tryParse(
                                  authProvider.currentUser?.id ?? '0') ??
                              0;

                          return Consumer<FriendshipProvider>(
                            builder: (innerCtx, friendshipProv, child) {
                              final isFriend = friendshipProv.friends
                                  .any((f) => f.id == targetUserId);
                              final hasPending = friendshipProv.pendingRequests
                                      .any((f) => f.id == targetUserId) ||
                                  friendshipProv.sentRequests
                                      .any((f) => f.id == targetUserId) ||
                                  friendshipProv.sentRequests
                                      .any((f) => f.username == targetUsername);

                              return Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: NeoCard(
                                  padding: const EdgeInsets.all(12),
                                  backgroundColor:
                                      isMe ? nb.pillPink : nb.surfaceAlt,
                                  borderColor:
                                      isMe ? AppColors.accentPink : nb.border,
                                  onTap: () {
                                    if (!isMe && targetUserId > 0) {
                                      final dummyFriend = FriendModel(
                                        id: targetUserId,
                                        username: targetUsername,
                                        avatar: player['avatar'],
                                        level: 1,
                                        currentLeague: 'Bronze',
                                        isOnline: false,
                                      );
                                      showModalBottomSheet(
                                        context: context,
                                        isScrollControlled: true,
                                        backgroundColor: Colors.transparent,
                                        builder: (modalCtx) =>
                                            FriendProfileModal(
                                          friend: dummyFriend,
                                          onRemove: () {},
                                        ),
                                      );
                                    }
                                  },
                                  child: Row(
                                    children: [
                                      CircleAvatar(
                                        radius: 20,
                                        backgroundColor: nb.surface,
                                        backgroundImage: avatarUrl != null
                                            ? NetworkImage(avatarUrl)
                                            : null,
                                        child: avatarUrl == null
                                            ? Icon(Icons.person_rounded,
                                                color: nb.mutedInk)
                                            : null,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              displayPlayer,
                                              style: TextStyle(
                                                color: isMe
                                                    ? AppColors.accentPink
                                                    : nb.ink,
                                                fontWeight: FontWeight.w900,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              '$correct/$total certas',
                                              style: TextStyle(
                                                color: nb.mutedInk,
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      NeoPill(
                                        label: '$pts pts',
                                        backgroundColor: AppColors.accentGold,
                                        textColor: AppColors.onBrightInk,
                                        tabularNumbers: true,
                                      ),
                                      if (!isMe &&
                                          targetUserId > 0 &&
                                          !isFriend) ...[
                                        const SizedBox(width: 8),
                                        NeoIconTile(
                                          icon: hasPending
                                              ? Icons.hourglass_top_rounded
                                              : Icons.person_add_rounded,
                                          semanticLabel: hasPending
                                              ? 'Pedido pendente para $displayPlayer'
                                              : 'Adicionar $displayPlayer aos amigos',
                                          backgroundColor: hasPending
                                              ? nb.surface
                                              : AppColors.accentSky,
                                          iconColor: hasPending
                                              ? nb.mutedInk
                                              : AppColors.onBrightInk,
                                          size: 34,
                                          iconSize: 17,
                                          onTap: hasPending
                                              ? null
                                              : () async {
                                                  try {
                                                    await friendshipProv
                                                        .sendFriendRequest(
                                                            currentUserId,
                                                            targetUsername);
                                                    if (context.mounted) {
                                                      AppSnackBar.showSuccess(
                                                        context,
                                                        'Pedido enviado para $displayPlayer!',
                                                      );
                                                    }
                                                  } catch (e) {
                                                    if (context.mounted) {
                                                      AppSnackBar.showError(
                                                        context,
                                                        'Erro ao enviar pedido.',
                                                      );
                                                    }
                                                  }
                                                },
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              );
                            },
                          );
                        }),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  String _formatDateTime(String isoString) {
    try {
      final dt = DateTime.parse(isoString).toLocal();
      return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year} às ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return isoString;
    }
  }
}
