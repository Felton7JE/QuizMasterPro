import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:quizmaster_pro/widgets/core/loading_logo.dart';
import '../../config/api_config.dart';
import '../../providers/core/auth_provider.dart';
import '../../providers/economy/store_provider.dart';
import '../../services/api_service.dart';
import '../../services/solo_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/neo_brutal_theme.dart';
import '../../utils/format_utils.dart';
import '../../widgets/core/app_bottom_nav_bar.dart';
import '../../widgets/core/app_logo_text.dart';
import '../../widgets/economy/vip_badge_widget.dart';
import '../../widgets/neo/neo_widgets.dart';
import '../../widgets/profile/cosmetic_avatar.dart';

class RankingScreen extends StatefulWidget {
  const RankingScreen({super.key});

  @override
  State<RankingScreen> createState() => _RankingScreenState();
}

class _RankingScreenState extends State<RankingScreen> {
  String _selectedGameMode = 'standard';
  String _selectedFilter = 'global';
  String _selectedCategory = 'all';

  List<Map<String, dynamic>> _topPlayers = [];
  List<Map<String, dynamic>> _allPlayers = [];
  bool _isLoading = true;
  bool _showFullRanking = false;

  @override
  void initState() {
    super.initState();
    _fetchRanking();
  }

  Future<void> _fetchRanking() async {
    setState(() => _isLoading = true);
    try {
      final authProvider = context.read<AuthProvider>();
      List<dynamic> data;

      if (_selectedGameMode == 'standard') {
        data = await authProvider.getRanking(
          period: _selectedFilter,
          category: _selectedCategory,
        );
      } else {
        final soloService = context.read<SoloService>();
        data = await soloService.getFreeModeLeaderboard(_selectedGameMode);
      }

      final mappedData = data.asMap().entries.map((entry) {
        final index = entry.key;
        final item = entry.value;

        if (_selectedGameMode == 'standard') {
          return {
            'rank': item['position'] ?? (index + 1),
            'name': item['username'] ?? 'User',
            'points': item['totalPoints'] ?? 0,
            'accuracy': item['accuracy']?.toInt() ?? 0,
            'games': item['gamesPlayed'] ?? 0,
            'streak': item['streak'] ?? 0,
            'level': item['level'] ?? 1,
            'avatar': item['avatar'],
            'change': 0,
            'badges':
                item['activeTitleName'] != null ? [item['activeTitleName']] : [],
            'bannerUrl': item['activeBannerUrl'],
            'activeFrameId': item['activeFrameId'],
            'activeAvatarId': item['activeAvatarId'],
            'isVip': item['isVip'] ?? false,
            'isCurrentUser': item['userId'] == authProvider.currentUser?.id,
          };
        } else {
          return {
            'rank': index + 1,
            'name': item['username'] ?? 'User',
            'points': item['score'] ?? 0,
            'accuracy': 0,
            'games': 0,
            'streak': item['highestStreak'] ?? 0,
            'level': 1,
            'avatar': item['avatar'],
            'change': 0,
            'badges': [],
            'bannerUrl': null,
            'activeFrameId': null,
            'activeAvatarId': null,
            'isVip': false,
            'isCurrentUser':
                item['username'] == authProvider.currentUser?.username,
          };
        }
      }).toList();

      if (!mounted) return;
      setState(() {
        final top20 = mappedData.take(20).toList();
        _topPlayers = top20.take(3).toList();
        if (top20.length > 3) {
          _allPlayers = top20.skip(3).toList();
        } else {
          _allPlayers = [];
        }

        // Garante que o utilizador atual aparece mesmo fora do Top 20
        final isCurrentUserInTop20 =
            top20.any((p) => p['isCurrentUser'] == true);
        if (!isCurrentUserInTop20) {
          final currentUserData = mappedData.firstWhere(
            (p) => p['isCurrentUser'] == true,
            orElse: () => <String, dynamic>{},
          );
          if (currentUserData.isNotEmpty) {
            _allPlayers.add(currentUserData);
          }
        }

        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Erro ao carregar ranking: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 600;

    return NeoScaffold(
      bottomNavigationBar: const AppBottomNavBar(activeIndex: 1),
      appBar: NeoAppBar(
        titleWidget: AppLogoText(fontSize: isSmallScreen ? 18 : 20),
        actions: [
          NeoPill(
            label: isSmallScreen ? 'Menu' : 'Voltar ao Menu',
            icon: Icons.home_rounded,
            backgroundColor: nb.surface,
            textColor: nb.ink,
            iconColor: AppColors.accentPink,
            onTap: () => Navigator.pushNamed(context, '/menu'),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: LoadingLogo(size: 60))
          : RefreshIndicator(
              onRefresh: _fetchRanking,
              color: AppColors.accentPink,
              backgroundColor: nb.surface,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.all(isSmallScreen ? 16 : 24),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 920),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Ranking Global',
                                    style: TextStyle(
                                      fontSize: isSmallScreen ? 26 : 32,
                                      fontWeight: FontWeight.w900,
                                      color: nb.ink,
                                      letterSpacing: -0.6,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  RichText(
                                    text: TextSpan(
                                      style: TextStyle(
                                        fontSize: isSmallScreen ? 13.5 : 15,
                                        color: nb.mutedInk,
                                        fontWeight: FontWeight.w600,
                                      ),
                                      children: [
                                        const TextSpan(
                                            text:
                                                'Veja os melhores jogadores do '),
                                        AppLogoText.getSpan(
                                            fontSize: isSmallScreen ? 13.5 : 15),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            NeoPill(
                              label: 'Top ${_topPlayers.length + _allPlayers.length}',
                              icon: Icons.emoji_events_rounded,
                              backgroundColor: nb.pillGold,
                              textColor: nb.ink,
                              iconColor: AppColors.accentGold,
                              tabularNumbers: true,
                            ),
                          ],
                        ),
                        SizedBox(height: isSmallScreen ? 18 : 24),
                        _buildRankingFilters(context, isSmallScreen),
                        SizedBox(height: isSmallScreen ? 20 : 28),
                        if (_topPlayers.isEmpty && _allPlayers.isEmpty)
                          NeoCard(
                            padding: const EdgeInsets.all(32),
                            backgroundColor: nb.surface,
                            child: Center(
                              child: Column(
                                children: [
                                  NeoIconTile(
                                    icon: Icons.leaderboard_outlined,
                                    backgroundColor: nb.surfaceAlt,
                                    iconColor: nb.mutedInk,
                                    size: 56,
                                    iconSize: 28,
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    'Nenhum jogador encontrado para este filtro.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: nb.mutedInk,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        else ...[
                          _buildPodiumSection(context, isSmallScreen),
                          SizedBox(height: isSmallScreen ? 22 : 28),
                          _buildRankingListSection(context, isSmallScreen),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
    );
  }

  Widget _buildNeoDropdown({
    required BuildContext context,
    required String value,
    required IconData icon,
    required Color iconColor,
    required List<DropdownMenuItem<String>> items,
    required ValueChanged<String?> onChanged,
  }) {
    final nb = context.nb;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      decoration: BoxDecoration(
        color: nb.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: nb.border, width: 1.8),
        boxShadow: nb.pillShadow(),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: iconColor),
          const SizedBox(width: 8),
          Expanded(
            child: DropdownButton<String>(
              value: value,
              style: TextStyle(
                color: nb.ink,
                fontWeight: FontWeight.w800,
                fontSize: 13.5,
              ),
              dropdownColor: nb.surface,
              iconEnabledColor: nb.ink,
              underline: const SizedBox.shrink(),
              isExpanded: true,
              items: items,
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRankingFilters(BuildContext context, bool isSmallScreen) {
    final nb = context.nb;
    return NeoCard(
      padding: const EdgeInsets.all(14),
      backgroundColor: nb.surfaceAlt,
      child: Column(
        children: [
          _buildNeoDropdown(
            context: context,
            value: _selectedGameMode,
            icon: Icons.sports_esports_rounded,
            iconColor: AppColors.accentPink,
            items: const [
              DropdownMenuItem(value: 'standard', child: Text('Modo Padrão')),
              DropdownMenuItem(
                  value: 'SURVIVAL', child: Text('Modo Sobrevivência')),
              DropdownMenuItem(
                  value: 'TIME_ATTACK', child: Text('Modo Contra o Tempo')),
            ],
            onChanged: (String? newValue) {
              if (newValue != null && newValue != _selectedGameMode) {
                setState(() => _selectedGameMode = newValue);
                _fetchRanking();
              }
            },
          ),
          if (_selectedGameMode == 'standard') ...[
            const SizedBox(height: 12),
            NeoSegmentedControl<String>(
              selectedValue: _selectedFilter,
              activeColor: AppColors.accentPink,
              items: const [
                NeoSegmentItem(
                  value: 'global',
                  label: 'Global',
                  icon: Icons.public_rounded,
                ),
                NeoSegmentItem(
                  value: 'weekly',
                  label: 'Semanal',
                  icon: Icons.calendar_today_rounded,
                ),
                NeoSegmentItem(
                  value: 'monthly',
                  label: 'Mensal',
                  icon: Icons.calendar_month_rounded,
                ),
              ],
              onChanged: (filter) {
                if (_selectedFilter != filter) {
                  setState(() => _selectedFilter = filter);
                  _fetchRanking();
                }
              },
            ),
            const SizedBox(height: 12),
            _buildNeoDropdown(
              context: context,
              value: _selectedCategory,
              icon: Icons.category_rounded,
              iconColor: AppColors.accentSky,
              items: const [
                DropdownMenuItem(
                    value: 'all', child: Text('Todas as Categorias')),
                DropdownMenuItem(value: 'math', child: Text('Matemática')),
                DropdownMenuItem(
                    value: 'portuguese', child: Text('Português')),
                DropdownMenuItem(value: 'history', child: Text('História')),
                DropdownMenuItem(value: 'geography', child: Text('Geografia')),
                DropdownMenuItem(value: 'science', child: Text('Ciências')),
              ],
              onChanged: (String? newValue) {
                if (newValue != null && newValue != _selectedCategory) {
                  setState(() => _selectedCategory = newValue);
                  _fetchRanking();
                }
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPodiumSection(BuildContext context, bool isSmallScreen) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // 2º Lugar
          Expanded(
            child: _topPlayers.length > 1
                ? _buildPodiumPlace(
                    context,
                    _topPlayers[1],
                    2,
                    isSmallScreen ? 96 : 155,
                    AppColors.accentSky,
                    isSmallScreen,
                  )
                : const SizedBox(),
          ),
          SizedBox(width: isSmallScreen ? 8 : 14),
          // 1º Lugar
          Expanded(
            child: _topPlayers.isNotEmpty
                ? _buildPodiumPlace(
                    context,
                    _topPlayers[0],
                    1,
                    isSmallScreen ? 128 : 205,
                    AppColors.accentGold,
                    isSmallScreen,
                  )
                : const SizedBox(),
          ),
          SizedBox(width: isSmallScreen ? 8 : 14),
          // 3º Lugar
          Expanded(
            child: _topPlayers.length > 2
                ? _buildPodiumPlace(
                    context,
                    _topPlayers[2],
                    3,
                    isSmallScreen ? 76 : 120,
                    AppColors.accentCoral,
                    isSmallScreen,
                  )
                : const SizedBox(),
          ),
        ],
      ),
    );
  }

  Widget _buildPodiumPlace(
    BuildContext context,
    Map<String, dynamic> player,
    int place,
    double height,
    Color placeColor,
    bool isSmallScreen,
  ) {
    final nb = context.nb;
    final storeProvider = context.read<StoreProvider>();
    final bannerUrl = storeProvider.getBannerUrl(player['activeBannerId']);
    final resolvedBanner = ApiConfig.resolveAssetUrl(bannerUrl);
    final hasBanner = resolvedBanner != null;
    final publicName =
        FormatUtils.formatPublicUsername(player['name']?.toString());
    final isVip = player['isVip'] == true;

    final fgInk = hasBanner ? Colors.white : nb.ink;
    final fgMuted = hasBanner ? Colors.white70 : nb.mutedInk;

    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        // Card do Jogador no Pódio
        Container(
          decoration: BoxDecoration(
            color: nb.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: place == 1 ? AppColors.accentGold : nb.border,
              width: place == 1 ? 2.5 : 2,
            ),
            boxShadow: nb.cardShadow(color: place == 1 ? AppColors.accentGold : null),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Stack(
              children: [
                if (hasBanner)
                  Positioned.fill(
                    child: CachedNetworkImage(
                      imageUrl: resolvedBanner,
                      httpHeaders: ApiService.token != null
                          ? {'Authorization': 'Bearer ${ApiService.token}'}
                          : null,
                      fit: BoxFit.cover,
                      color: Colors.black.withValues(alpha: 0.65),
                      colorBlendMode: BlendMode.darken,
                      placeholder: (context, url) =>
                          Container(color: nb.surface),
                      errorWidget: (context, url, error) =>
                          const SizedBox.shrink(),
                    ),
                  ),
                Padding(
                  padding: EdgeInsets.all(isSmallScreen ? 8 : 14),
                  child: Column(
                    children: [
                      if (place == 1)
                        const Padding(
                          padding: EdgeInsets.only(bottom: 4),
                          child: Icon(
                            Icons.workspace_premium_rounded,
                            color: AppColors.accentGold,
                            size: 20,
                          ),
                        ),
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: nb.border, width: 2),
                            ),
                            child: CosmeticAvatar(
                              radius: place == 1
                                  ? (isSmallScreen ? 24 : 36)
                                  : (isSmallScreen ? 18 : 28),
                              avatarUrl: player['avatar']?.toString(),
                              username: publicName,
                              activeAvatarId: player['activeAvatarId'],
                              activeFrameId: player['activeFrameId'],
                              isVip: false,
                            ),
                          ),
                          Positioned(
                            bottom: -4,
                            right: -4,
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: isSmallScreen ? 5 : 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: placeColor,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: nb.border,
                                  width: 1.5,
                                ),
                              ),
                              child: Text(
                                '$placeº',
                                style: TextStyle(
                                  fontSize: isSmallScreen ? 9 : 11,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.onBrightInk,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: isSmallScreen ? 8 : 10),
                      VipUsernameText(
                        username: publicName,
                        isVip: isVip,
                        style: TextStyle(
                          fontSize: isSmallScreen ? 11.5 : 14.5,
                          fontWeight: FontWeight.w900,
                          color: fgInk,
                        ),
                        showBadge: false,
                      ),
                      if (isVip) ...[
                        const SizedBox(height: 3),
                        const NeoPill(
                          label: 'VIP',
                          backgroundColor: AppColors.accentGold,
                          textColor: AppColors.onBrightInk,
                          padding:
                              EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                          fontSize: 8.5,
                        ),
                      ],
                      SizedBox(height: isSmallScreen ? 4 : 8),
                      if (!isSmallScreen) ...[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            Column(
                              children: [
                                Text(
                                  '${player['points']}',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w900,
                                    color: fgInk,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures()
                                    ],
                                  ),
                                ),
                                Text(
                                  'Pontos',
                                  style:
                                      TextStyle(fontSize: 10, color: fgMuted),
                                ),
                              ],
                            ),
                            Column(
                              children: [
                                Text(
                                  '${player['accuracy']}%',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w900,
                                    color: fgInk,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures()
                                    ],
                                  ),
                                ),
                                Text(
                                  'Precisão',
                                  style:
                                      TextStyle(fontSize: 10, color: fgMuted),
                                ),
                              ],
                            ),
                          ],
                        ),
                        if (player['badges'] is List &&
                            (player['badges'] as List).isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 4,
                            children: (player['badges'] as List)
                                .map<Widget>((badge) => NeoPill(
                                      label: '$badge',
                                      backgroundColor: placeColor,
                                      textColor: AppColors.onBrightInk,
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 6, vertical: 2),
                                      fontSize: 9,
                                    ))
                                .toList(),
                          ),
                        ],
                      ] else
                        NeoPill(
                          label: '${player['points']} pts',
                          backgroundColor: placeColor,
                          textColor: AppColors.onBrightInk,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 2),
                          fontSize: 10,
                          tabularNumbers: true,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        // Base escalonada Neo-Brutal
        Container(
          height: height,
          width: double.infinity,
          decoration: BoxDecoration(
            color: placeColor,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(12),
              topRight: Radius.circular(12),
              bottomLeft: Radius.circular(6),
              bottomRight: Radius.circular(6),
            ),
            border: Border.all(color: nb.border, width: 2),
            boxShadow: nb.cardShadow(),
          ),
          child: Center(
            child: Text(
              '$place',
              style: TextStyle(
                fontSize: isSmallScreen ? 32 : 46,
                fontWeight: FontWeight.w900,
                color: AppColors.onBrightInk,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRankingListSection(BuildContext context, bool isSmallScreen) {
    final nb = context.nb;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Classificação Completa',
              style: TextStyle(
                fontSize: isSmallScreen ? 18 : 22,
                fontWeight: FontWeight.w900,
                color: nb.ink,
                letterSpacing: -0.3,
              ),
            ),
            if (!isSmallScreen && _allPlayers.isNotEmpty)
              NeoPill(
                label: '${_allPlayers.length} classificados',
                backgroundColor: nb.surfaceAlt,
                textColor: nb.mutedInk,
                tabularNumbers: true,
              ),
          ],
        ),
        SizedBox(height: isSmallScreen ? 12 : 14),
        if (!isSmallScreen && _allPlayers.isNotEmpty) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: nb.surfaceAlt,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: nb.border, width: 1.8),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 48,
                  child: Text('POS',
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          color: nb.mutedInk)),
                ),
                Expanded(
                  flex: 3,
                  child: Text('JOGADOR',
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          color: nb.mutedInk)),
                ),
                SizedBox(
                  width: 72,
                  child: Text('PONTOS',
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          color: nb.mutedInk)),
                ),
                SizedBox(
                  width: 72,
                  child: Text('PRECISÃO',
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          color: nb.mutedInk)),
                ),
                SizedBox(
                  width: 56,
                  child: Text('JOGOS',
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          color: nb.mutedInk)),
                ),
                SizedBox(
                  width: 64,
                  child: Text('SEQ.',
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          color: nb.mutedInk)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
        ...(_showFullRanking ? _allPlayers : _allPlayers.take(47))
            .map((player) => _buildPlayerRow(context, player, isSmallScreen)),
        if (_allPlayers.length > 47)
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: NeoButton(
                label: _showFullRanking
                    ? 'Mostrar Menos'
                    : 'Mostrar Top ${_allPlayers.length + 3}',
                icon: _showFullRanking
                    ? Icons.keyboard_arrow_up_rounded
                    : Icons.keyboard_arrow_down_rounded,
                variant: NeoButtonVariant.surface,
                onPressed: () {
                  setState(() => _showFullRanking = !_showFullRanking);
                },
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildPlayerRow(
    BuildContext context,
    Map<String, dynamic> player,
    bool isSmallScreen,
  ) {
    final nb = context.nb;
    final isCurrentUser = player['isCurrentUser'] == true;
    final resolvedBanner = ApiConfig.resolveAssetUrl(player['bannerUrl']);
    final hasBanner = resolvedBanner != null;

    return Container(
      margin: EdgeInsets.only(bottom: isSmallScreen ? 8 : 10),
      decoration: BoxDecoration(
        color: isCurrentUser ? nb.pillPink : nb.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isCurrentUser ? AppColors.accentPink : nb.border,
          width: isCurrentUser ? 2.5 : 2,
        ),
        boxShadow: isCurrentUser
            ? nb.cardShadow(color: AppColors.accentPink)
            : nb.cardShadow(),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Stack(
          children: [
            if (hasBanner)
              Positioned.fill(
                child: CachedNetworkImage(
                  imageUrl: resolvedBanner,
                  httpHeaders: ApiService.token != null
                      ? {'Authorization': 'Bearer ${ApiService.token}'}
                      : null,
                  fit: BoxFit.cover,
                  color: Colors.black.withValues(alpha: 0.65),
                  colorBlendMode: BlendMode.darken,
                  placeholder: (context, url) => Container(color: nb.surface),
                  errorWidget: (context, url, error) =>
                      const SizedBox.shrink(),
                ),
              ),
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: isSmallScreen ? 12 : 16,
                vertical: isSmallScreen ? 10 : 12,
              ),
              child: isSmallScreen
                  ? _buildMobilePlayerRow(
                      context, player, isCurrentUser, hasBanner)
                  : _buildDesktopPlayerRow(
                      context, player, isCurrentUser, hasBanner),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMobilePlayerRow(
    BuildContext context,
    Map<String, dynamic> player,
    bool isCurrentUser,
    bool hasBanner,
  ) {
    final nb = context.nb;
    final fgInk = hasBanner ? Colors.white : nb.ink;
    final fgMuted = hasBanner ? Colors.white70 : nb.mutedInk;
    final publicName =
        FormatUtils.formatPublicUsername(player['name']?.toString());

    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isCurrentUser ? AppColors.accentPink : nb.surfaceAlt,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: nb.border, width: 1.5),
          ),
          child: Text(
            '${player['rank']}',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w900,
              color: isCurrentUser ? Colors.white : nb.ink,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        const SizedBox(width: 10),
        CosmeticAvatar(
          radius: 21,
          avatarUrl: player['avatar']?.toString(),
          username: publicName,
          activeAvatarId: player['activeAvatarId'],
          activeFrameId: player['activeFrameId'],
          isVip: false,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: VipUsernameText(
                      username: publicName,
                      isVip: player['isVip'] == true,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        color: isCurrentUser && !hasBanner
                            ? AppColors.accentPink
                            : fgInk,
                      ),
                    ),
                  ),
                  if (isCurrentUser) ...[
                    const SizedBox(width: 6),
                    const NeoPill(
                      label: 'VOCÊ',
                      backgroundColor: AppColors.accentPink,
                      textColor: Colors.white,
                      padding:
                          EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                      fontSize: 9,
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 3),
              Row(
                children: [
                  Text(
                    'Nível ${player['level']}',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: fgMuted,
                    ),
                  ),
                  Text(' · ', style: TextStyle(color: fgMuted)),
                  Text(
                    '${player['accuracy']}% precisão',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: fgMuted,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '${player['points']} pts',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w900,
                color: hasBanner ? AppColors.accentGold : nb.ink,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 2),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.local_fire_department_rounded,
                  size: 13,
                  color: (player['streak'] ?? 0) >= 3
                      ? AppColors.accentCoral
                      : fgMuted,
                ),
                const SizedBox(width: 2),
                Text(
                  '${player['streak']}',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: fgMuted,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildDesktopPlayerRow(
    BuildContext context,
    Map<String, dynamic> player,
    bool isCurrentUser,
    bool hasBanner,
  ) {
    final nb = context.nb;
    final fgInk = hasBanner ? Colors.white : nb.ink;
    final fgMuted = hasBanner ? Colors.white70 : nb.mutedInk;
    final publicName =
        FormatUtils.formatPublicUsername(player['name']?.toString());

    return Row(
      children: [
        SizedBox(
          width: 48,
          child: Row(
            children: [
              Text(
                '${player['rank']}',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                  color: isCurrentUser && !hasBanner
                      ? AppColors.accentPink
                      : fgInk,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              if ((player['change'] ?? 0) != 0) ...[
                const SizedBox(width: 4),
                Icon(
                  (player['change'] as int) > 0
                      ? Icons.arrow_upward_rounded
                      : Icons.arrow_downward_rounded,
                  size: 13,
                  color: (player['change'] as int) > 0
                      ? AppColors.accentMint
                      : AppColors.error,
                ),
              ],
            ],
          ),
        ),
        Expanded(
          flex: 3,
          child: Row(
            children: [
              CosmeticAvatar(
                radius: 22,
                avatarUrl: player['avatar']?.toString(),
                username: publicName,
                activeAvatarId: player['activeAvatarId'],
                activeFrameId: player['activeFrameId'],
                isVip: false,
              ),
              const SizedBox(width: 12),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    VipUsernameText(
                      username: publicName,
                      isVip: player['isVip'] == true,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        color: isCurrentUser && !hasBanner
                            ? AppColors.accentPink
                            : fgInk,
                      ),
                    ),
                    Text(
                      'Nível ${player['level']}',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: fgMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          width: 72,
          child: Text(
            '${player['points']}',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: fgInk,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        SizedBox(
          width: 72,
          child: Text(
            '${player['accuracy']}%',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: fgInk,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        SizedBox(
          width: 56,
          child: Text(
            '${player['games']}',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: fgInk,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        SizedBox(
          width: 64,
          child: Row(
            children: [
              Text(
                '${player['streak']}',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: fgInk,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.local_fire_department_rounded,
                size: 14,
                color: (player['streak'] ?? 0) >= 3
                    ? AppColors.accentCoral
                    : fgMuted,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
