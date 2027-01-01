import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../config/api_config.dart';
import '../../../models/friend_model.dart';
import '../../../models/user_model.dart';
import '../../../providers/economy/store_provider.dart';
import '../../../services/api_service.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/neo_brutal_theme.dart';
import '../../../utils/format_utils.dart';
import '../../../widgets/core/loading_logo.dart';
import '../../../widgets/economy/vip_badge_widget.dart';
import '../../../widgets/neo/neo_widgets.dart';
import '../../../widgets/profile/cosmetic_avatar.dart';
import '../../multiplayer/create_room_screen.dart';

class FriendProfileModal extends StatefulWidget {
  final FriendModel friend;
  final VoidCallback onRemove;

  const FriendProfileModal({
    super.key,
    required this.friend,
    required this.onRemove,
  });

  @override
  State<FriendProfileModal> createState() => _FriendProfileModalState();
}

class _FriendProfileModalState extends State<FriendProfileModal> {
  UserModel? _fullProfile;
  List<dynamic> _purchasedItems = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    try {
      final data = await ApiService().get('/api/users/${widget.friend.id}');
      final itemsData = await ApiService()
          .getList('/api/store/items/purchased/${widget.friend.id}');

      if (!mounted) return;
      setState(() {
        _fullProfile = UserModel.fromJson(data);
        _purchasedItems = itemsData;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;

    if (_isLoading) {
      return Container(
        height: 300,
        decoration: BoxDecoration(
          color: nb.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border.all(color: nb.border, width: 2),
        ),
        child: const Center(child: LoadingLogo(size: 60)),
      );
    }

    if (_error != null || _fullProfile == null) {
      return Container(
        height: 300,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: nb.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border.all(color: nb.border, width: 2),
        ),
        child: Center(
          child: Text(
            'Erro ao carregar perfil.\n${_error ?? ""}',
            textAlign: TextAlign.center,
            style: TextStyle(color: nb.mutedInk, fontWeight: FontWeight.w700),
          ),
        ),
      );
    }

    final user = _fullProfile!;
    final storeProvider = context.read<StoreProvider>();
    final bannerUrl = storeProvider.getBannerUrl(user.activeBannerId);
    final resolvedBanner = ApiConfig.resolveAssetUrl(bannerUrl);
    final displayName = FormatUtils.formatPublicUsername(user.username);

    String activeTitleLabel = 'Novato';
    if (user.activeTitleId != null) {
      try {
        final activeTitle = storeProvider.availableTitles.firstWhere(
          (t) => t.id == user.activeTitleId,
        );
        activeTitleLabel = activeTitle.name;
      } catch (_) {}
    }

    return Container(
      decoration: BoxDecoration(
        color: nb.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border.all(color: nb.border, width: 2.2),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Banner & Avatar Section
            Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.topCenter,
              children: [
                Container(
                  height: 124,
                  decoration: BoxDecoration(
                    color: nb.heroBg,
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(21)),
                    border: Border(
                      bottom: BorderSide(color: nb.border, width: 2),
                    ),
                    image: resolvedBanner != null
                        ? DecorationImage(
                            image: CachedNetworkImageProvider(
                              resolvedBanner,
                              headers: ApiService.token != null
                                  ? {
                                      'Authorization':
                                          'Bearer ${ApiService.token}'
                                    }
                                  : null,
                            ),
                            fit: BoxFit.cover,
                            colorFilter: ColorFilter.mode(
                              Colors.black.withValues(alpha: 0.45),
                              BlendMode.darken,
                            ),
                          )
                        : null,
                  ),
                ),
                Positioned(
                  top: 10,
                  child: Container(
                    width: 42,
                    height: 5,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.65),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                Positioned(
                  top: 74,
                  child: Stack(
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: nb.border, width: 2.5),
                        ),
                        child: CosmeticAvatar(
                          radius: 44,
                          avatarUrl: user.avatar,
                          username: displayName,
                          activeAvatarId: user.activeAvatarId,
                          activeFrameId: user.activeFrameId,
                          isVip: false,
                        ),
                      ),
                      Positioned(
                        bottom: 2,
                        right: 2,
                        child: Container(
                          width: 20,
                          height: 20,
                          decoration: BoxDecoration(
                            color: widget.friend.isOnline
                                ? AppColors.accentMint
                                : nb.mutedInk,
                            shape: BoxShape.circle,
                            border: Border.all(color: nb.surface, width: 3),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 54),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: VipUsernameText(
                          username: displayName,
                          isVip: user.isVip,
                          style: TextStyle(
                            color: nb.ink,
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                          ),
                          showBadge: false,
                        ),
                      ),
                      if (user.isVip) ...[
                        const SizedBox(width: 8),
                        const NeoPill(
                          label: 'VIP',
                          icon: Icons.workspace_premium_rounded,
                          backgroundColor: AppColors.accentGold,
                          textColor: AppColors.onBrightInk,
                          padding:
                              EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          fontSize: 10,
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    alignment: WrapAlignment.center,
                    children: [
                      NeoPill(
                        label: activeTitleLabel,
                        backgroundColor: AppColors.accentPink,
                        textColor: Colors.white,
                      ),
                      NeoPill(
                        label: 'Nível ${user.level} • ${user.currentLeague}',
                        backgroundColor: nb.surfaceAlt,
                        textColor: nb.ink,
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  NeoStatRow(
                    backgroundColor: nb.surfaceAlt,
                    items: [
                      NeoStatItem(
                        label: 'Vitórias',
                        value: '${user.gamesWon}',
                        valueColor: AppColors.accentGold,
                      ),
                      NeoStatItem(
                        label: 'Derrotas',
                        value: '${user.gamesPlayed - user.gamesWon}',
                        valueColor: AppColors.error,
                      ),
                      NeoStatItem(
                        label: 'Partidas',
                        value: '${user.gamesPlayed}',
                        valueColor: AppColors.accentSky,
                      ),
                      NeoStatItem(
                        label: 'Precisão',
                        value: '${user.accuracy.toStringAsFixed(1)}%',
                        valueColor: AppColors.accentMint,
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  if (_purchasedItems.isNotEmpty) ...[
                    _buildPurchasedItems(context),
                    const SizedBox(height: 24),
                  ],

                  Row(
                    children: [
                      Expanded(
                        child: NeoButton(
                          label: 'Desafiar',
                          icon: Icons.sports_esports_rounded,
                          variant: NeoButtonVariant.primary,
                          fullWidth: true,
                          onPressed: () {
                            Navigator.pop(context);
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => CreateRoomScreen(
                                  initialMode: 'duel',
                                  invitedFriendId: widget.friend.id.toString(),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      NeoButton(
                        label: 'Remover',
                        icon: Icons.person_remove_rounded,
                        variant: NeoButtonVariant.danger,
                        onPressed: () {
                          Navigator.pop(context);
                          showDialog(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              backgroundColor: nb.surface,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(18),
                                side: BorderSide(color: nb.border, width: 2.2),
                              ),
                              title: Text(
                                'Remover Amigo',
                                style: TextStyle(
                                  color: nb.ink,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              content: Text(
                                'Tens a certeza que queres remover $displayName da tua lista?',
                                style: TextStyle(
                                  color: nb.mutedInk,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx),
                                  child: Text(
                                    'Cancelar',
                                    style: TextStyle(
                                      color: nb.mutedInk,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                NeoButton(
                                  label: 'Remover',
                                  variant: NeoButtonVariant.danger,
                                  height: 38,
                                  onPressed: () {
                                    Navigator.pop(ctx);
                                    widget.onRemove();
                                  },
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPurchasedItems(BuildContext context) {
    final nb = context.nb;
    final titles =
        _purchasedItems.where((i) => i['storeItem']?['type'] == 'TITLE').toList();
    final frames = _purchasedItems
        .where((i) => i['storeItem']?['type'] == 'PROFILE_FRAME')
        .toList();
    final banners = _purchasedItems
        .where((i) => i['storeItem']?['type'] == 'BANNER')
        .toList();
    final avatars = _purchasedItems
        .where((i) => i['storeItem']?['type'] == 'AVATAR')
        .toList();
    final phrases = _purchasedItems
        .where((i) => i['storeItem']?['type'] == 'TEXT_PHRASE')
        .toList();
    final emotes = _purchasedItems
        .where((i) =>
            i['storeItem']?['type'] == 'EMOTE' ||
            i['storeItem']?['type'] == 'EMOJI')
        .toList();

    return NeoCard(
      padding: const EdgeInsets.all(14),
      backgroundColor: nb.surfaceAlt,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              'Coleção (${_purchasedItems.length})',
              style: TextStyle(
                color: nb.ink,
                fontSize: 16,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (titles.isNotEmpty)
            _buildItemsRow(
                context, 'Títulos (${titles.length})', titles, Icons.label_rounded),
          if (frames.isNotEmpty)
            _buildItemsRow(context, 'Molduras (${frames.length})', frames,
                Icons.crop_square_rounded),
          if (banners.isNotEmpty)
            _buildItemsRow(context, 'Banners (${banners.length})', banners,
                Icons.image_rounded),
          if (avatars.isNotEmpty)
            _buildItemsRow(context, 'Avatares (${avatars.length})', avatars,
                Icons.person_rounded),
          if (phrases.isNotEmpty)
            _buildItemsRow(context, 'Frases (${phrases.length})', phrases,
                Icons.chat_bubble_rounded),
          if (emotes.isNotEmpty)
            _buildItemsRow(context, 'Emojis & Reações (${emotes.length})',
                emotes, Icons.sentiment_satisfied_alt_rounded),
        ],
      ),
    );
  }

  Widget _buildItemsRow(
    BuildContext context,
    String title,
    List<dynamic> items,
    IconData icon,
  ) {
    final nb = context.nb;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppColors.accentGold, size: 15),
              const SizedBox(width: 6),
              Text(
                title,
                style: TextStyle(
                  color: nb.ink,
                  fontWeight: FontWeight.w800,
                  fontSize: 12.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: items.map((item) {
                final storeItem = item['storeItem'] ?? {};
                final name = storeItem['name'] ?? 'Item';
                final isEquipped = item['isEquipped'] == true;
                return NeoPill(
                  label: '$name',
                  icon: isEquipped ? Icons.check_circle_rounded : null,
                  backgroundColor:
                      isEquipped ? AppColors.accentGold : nb.surface,
                  textColor: isEquipped ? AppColors.onBrightInk : nb.ink,
                  iconColor: isEquipped ? AppColors.onBrightInk : nb.mutedInk,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  fontSize: 11.5,
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}
