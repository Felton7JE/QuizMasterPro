import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'dart:async';
import '../../config/api_config.dart';
import '../../models/mission_model.dart';
import '../../models/store_item.dart';
import '../../models/title_model.dart';
import '../../providers/core/auth_provider.dart';
import '../../providers/core/theme_provider.dart';
import '../../providers/economy/mission_provider.dart';
import '../../providers/economy/store_provider.dart';
import '../../services/app_audio_service.dart';
import '../../services/api_service.dart';
import '../../services/billing_service.dart';
import '../../services/solo_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/neo_brutal_theme.dart';
import '../../utils/format_utils.dart';
import '../../utils/snackbar_utils.dart';
import '../../widgets/core/app_bottom_nav_bar.dart';
import '../../widgets/core/app_logo_text.dart';
import '../../widgets/core/exit_confirm_scope.dart';
import '../../widgets/core/loading_logo.dart';
import '../../widgets/neo/neo_widgets.dart';
import '../../widgets/profile/cosmetic_avatar.dart';
import '../../widgets/economy/crystal_balance_chip.dart';
import '../../widgets/economy/vip_badge_widget.dart';
import '../../widgets/core/meu_quiz_logo_text.dart';
import '../../widgets/core/local_asset_image.dart';
import '../menu/widgets/recent_activity_section.dart';
import '../menu/widgets/user_gamification_header.dart';
import '../menu/widgets/welcome_section.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;
  bool _musicStarted = false;
  late final PageController _pageController;

  final List<Widget> _pages = const [
    _MenuPageWrapper(),
    _RankingPageWrapper(),
    _StorePageWrapper(),
    _QuestsPageWrapper(),
  ];

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_musicStarted) {
      _musicStarted = true;
      context.read<AppAudioService>().playMenuMusic();
    }
  }

  void _onTabTapped(int index) {
    if (index == _currentIndex) return;

    if (index == 2) {
      final store = context.read<StoreProvider>();
      if (store.availableItems.isEmpty && store.availableTitles.isEmpty) {
        store.loadAllData();
      }
    }

    setState(() => _currentIndex = index);
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
    );
  }

  void _returnToMenu() {
    _pageController.animateToPage(
      0,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ExitConfirmScope(
      title: 'Sair do MeuQuiz+?',
      message: 'Tens a certeza que queres fechar a aplicação?',
      confirmLabel: 'Fechar app',
      cancelLabel: 'Ficar',
      icon: Icons.power_settings_new_rounded,
      onConfirm: () => SystemNavigator.pop(),
      onBack: _currentIndex == 0 ? null : _returnToMenu,
      child: _buildScreen(context),
    );
  }

  Widget _buildScreen(BuildContext context) {
    final nb = context.nb;
    final themeProvider = context.watch<ThemeProvider>();

    return NeoScaffold(
      appBar: _currentIndex == 0
          ? NeoAppBar(
              showBack: false,
              titleWidget: const AppLogoText(fontSize: 19),
              actions: [
                NeoPill(
                  label: themeProvider.isDarkMode ? 'Noite' : 'Dia',
                  icon: themeProvider.isDarkMode
                      ? Icons.dark_mode_rounded
                      : Icons.light_mode_rounded,
                  backgroundColor: nb.surface,
                  iconColor: AppColors.accentGold,
                  fontSize: 11,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                  onTap: themeProvider.toggleTheme,
                ),
                const SizedBox(width: 4),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints:
                      const BoxConstraints(minWidth: 34, minHeight: 34),
                  icon: Icon(Icons.people_alt_rounded, color: nb.ink, size: 21),
                  tooltip: 'Amigos',
                  onPressed: () =>
                      Navigator.pushNamed(context, '/social', arguments: 0),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints:
                      const BoxConstraints(minWidth: 34, minHeight: 34),
                  icon: Icon(Icons.settings_rounded, color: nb.ink, size: 21),
                  tooltip: 'Configurações',
                  onPressed: () => Navigator.pushNamed(context, '/settings'),
                ),
                const SizedBox(width: 4),
                Consumer<AuthProvider>(
                  builder: (context, authProvider, child) {
                    final user = authProvider.currentUser;
                    if (user == null) {
                      return NeoPill(
                        label: 'Entrar',
                        backgroundColor: AppColors.accentGold,
                        textColor: AppColors.onBrightInk,
                        onTap: () => Navigator.pushNamed(context, '/login'),
                      );
                    }
                    return InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => Navigator.pushNamed(context, '/profile'),
                      child: CosmeticAvatar(
                        radius: 19,
                        avatarUrl: user.avatar,
                        username: user.username,
                        activeAvatarId: user.activeAvatarId,
                        activeFrameId: user.activeFrameId,
                        isVip: user.isVip,
                      ),
                    );
                  },
                ),
              ],
            )
          : null,
      body: PageView(
        controller: _pageController,
        physics: const PageScrollPhysics(),
        onPageChanged: (index) => setState(() => _currentIndex = index),
        children: _pages,
      ),
      bottomNavigationBar: AppBottomNavBar(
        activeIndex: _currentIndex,
        onTabTap: _onTabTapped,
      ),
    );
  }
}

/// Wrapper para MenuScreen - usa o corpo do MenuScreen sem BottomNavigationBar
class _MenuPageWrapper extends StatelessWidget {
  const _MenuPageWrapper();

  @override
  Widget build(BuildContext context) {
    // MenuScreen's _buildScreen is private, so we recreate the menu content here
    final nb = context.nb;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const UserGamificationHeader(),
          const SizedBox(height: 14),
          const WelcomeSection(),
          const SizedBox(height: 22),
          _buildModesBentoGrid(context, nb),
          const SizedBox(height: 22),
          const RecentActivitySection(),
        ],
      ),
    );
  }

  Widget _buildModesBentoGrid(BuildContext context, NeoBrutalTheme nb) {
    final modes = [
      (
        'Modos Solo',
        'Aventura & Passe',
        Icons.person_rounded,
        AppColors.accentGold,
        '/solo_modes',
      ),
      (
        'Online & Salas',
        '1v1, Equipa & Arena',
        Icons.public_rounded,
        AppColors.accentPink,
        '/online_modes',
      ),
      (
        'Estudo IA',
        'Flashcards & PDFs',
        Icons.school_rounded,
        AppColors.accentLime,
        '/study_modes',
      ),
      (
        'Modo Livre',
        'Treino & Sobrevivência',
        Icons.bolt_rounded,
        AppColors.accentSky,
        '/free-mode',
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Modos de Jogo',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w900,
            color: nb.ink,
          ),
        ),
        const SizedBox(height: 10),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: modes.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.32,
          ),
          itemBuilder: (context, index) {
            final (title, subtitle, icon, color, route) = modes[index];
            return NeoCard(
              onTap: () => Navigator.pushNamed(context, route),
              padding: const EdgeInsets.all(13),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  NeoIconTile(
                    icon: icon,
                    backgroundColor: color,
                    size: 40,
                    iconSize: 20,
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: nb.ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: nb.mutedInk,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

/// Wrapper para RankingScreen - usa o corpo do RankingScreen sem BottomNavigationBar
class _RankingPageWrapper extends StatelessWidget {
  const _RankingPageWrapper();

  @override
  Widget build(BuildContext context) {
    // Precisamos acessar o build do RankingScreen sem o bottomNavigationBar
    // O RankingScreen usa NeoScaffold com bottomNavigationBar: const AppBottomNavBar(activeIndex: 1)
    // Vamos criar uma versão que não tem o bottomNavigationBar
    return _RankingScreenBody();
  }
}

/// Corpo do RankingScreen sem BottomNavigationBar
class _RankingScreenBody extends StatefulWidget {
  const _RankingScreenBody();

  @override
  State<_RankingScreenBody> createState() => _RankingScreenBodyState();
}

class _RankingScreenBodyState extends State<_RankingScreenBody>
    with AutomaticKeepAliveClientMixin<_RankingScreenBody> {
  @override
  bool get wantKeepAlive => true;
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
            'badges': item['activeTitleName'] != null
                ? [item['activeTitleName']]
                : [],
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
    super.build(context);
    final nb = context.nb;
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 600;

    return NeoScaffold(
      appBar: NeoAppBar(
        showBack: false,
        titleWidget: AppLogoText(fontSize: isSmallScreen ? 18 : 20),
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
                                            fontSize:
                                                isSmallScreen ? 13.5 : 15),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            NeoPill(
                              label:
                                  'Top ${_topPlayers.length + _allPlayers.length}',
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
                DropdownMenuItem(value: 'portuguese', child: Text('Português')),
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
        Container(
          decoration: BoxDecoration(
            color: nb.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: place == 1 ? AppColors.accentGold : nb.border,
              width: place == 1 ? 2.5 : 2,
            ),
            boxShadow:
                nb.cardShadow(color: place == 1 ? AppColors.accentGold : null),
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
                  errorWidget: (context, url, error) => const SizedBox.shrink(),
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
                      padding: EdgeInsets.symmetric(horizontal: 6, vertical: 1),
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

/// Wrapper para StoreScreen - usa o corpo do StoreScreen sem BottomNavigationBar
class _StorePageWrapper extends StatelessWidget {
  const _StorePageWrapper();

  @override
  Widget build(BuildContext context) {
    return const _StoreScreenBody();
  }
}

/// Corpo do StoreScreen sem BottomNavigationBar
class _StoreScreenBody extends StatefulWidget {
  const _StoreScreenBody();

  @override
  State<_StoreScreenBody> createState() => _StoreScreenBodyState();
}

class _StoreScreenBodyState extends State<_StoreScreenBody>
    with
        SingleTickerProviderStateMixin,
        AutomaticKeepAliveClientMixin<_StoreScreenBody> {
  @override
  bool get wantKeepAlive => true;
  late TabController _tabController;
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
    super.build(context);
    final nb = context.nb;
    final user = context.watch<AuthProvider>().currentUser;
    final coins = user?.coins ?? 0;
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 600;

    return NeoScaffold(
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
              labelStyle:
                  const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
              unselectedLabelStyle:
                  const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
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
        const SliverToBoxAdapter(
            child: _EmptyState(message: 'Nenhum item disponível.')),
      ];
    }
    final grouped = <String, List<StoreItem>>{};
    for (final item in items) {
      grouped.putIfAbsent(item.type, () => []).add(item);
    }
    final categoryOrder = [
      'Banners',
      'Molduras',
      'Avatares',
      'Frases',
      'Outros'
    ];
    return categoryOrder.where((cat) => grouped.containsKey(cat)).expand((cat) {
      final catItems = grouped[cat]!;
      return [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text(
              cat.toUpperCase(),
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w900,
                color: nb.mutedInk,
                letterSpacing: 0.5,
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: SizedBox(
            height: 220,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              itemCount: catItems.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (_, index) => cardBuilder(catItems[index]),
            ),
          ),
        ),
      ];
    }).toList();
  }

  Widget _buildCosmeticsTab(StoreProvider store) {
    return CustomScrollView(
      slivers: [
        ..._buildCarousels(store.availableItems, store, (item) {
          final isOwned = store.purchasedItems.any((e) => e.id == item.id);
          return _StoreItemCard(
            item: item,
            isOwned: isOwned,
            onTap: () => _showItemDetail(context, item, isOwned),
          );
        }),
        const SliverToBoxAdapter(child: SizedBox(height: 24)),
      ],
    );
  }

  Widget _buildTitlesTab(StoreProvider store) {
    if (store.availableTitles.isEmpty) {
      return const Center(
          child: _EmptyState(message: 'Nenhum título disponível.'));
    }
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 1.1,
      ),
      itemCount: store.availableTitles.length,
      itemBuilder: (context, index) {
        final title = store.availableTitles[index];
        final isOwned = store.earnedTitles.any((e) => e.id == title.id);
        return _TitleCard(
          title: title,
          isOwned: isOwned,
          onTap: () => _showTitleDetail(context, title, isOwned),
        );
      },
    );
  }

  Widget _buildCrystalsAndVipTab(BuildContext context, StoreProvider store) {
    final nb = context.nb;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Packs de Cristais',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w900,
              color: nb.ink,
            ),
          ),
          const SizedBox(height: 12),
          ...BillingService.crystalPacks.map((pack) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _CrystalPackCard(pack: pack),
              )),
          const SizedBox(height: 24),
          Text(
            'Planos VIP',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w900,
              color: nb.ink,
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _VipPlanCard(plan: BillingService.vipPassSpec),
          ),
        ],
      ),
    );
  }

  Widget _buildShimmerGrid() {
    return const Center(child: LoadingLogo(size: 56));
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
                size: 52,
                iconSize: 28,
              ),
              const SizedBox(height: 12),
              Text(
                'Erro ao carregar loja:\n${store.error}',
                style: TextStyle(color: nb.ink, fontWeight: FontWeight.w700),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              NeoButton(
                label: 'Tentar Novamente',
                icon: Icons.refresh_rounded,
                onPressed: () => context.read<StoreProvider>().loadAllData(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showItemDetail(BuildContext context, StoreItem item, bool isOwned) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _ItemDetailSheet(item: item, isOwned: isOwned),
    );
  }

  void _showTitleDetail(BuildContext context, TitleModel title, bool isOwned) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _TitleDetailSheet(title: title, isOwned: isOwned),
    );
  }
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

class _EmptyState extends StatelessWidget {
  final String message;
  const _EmptyState({required this.message});
  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Center(
        child: Text(message,
            style: TextStyle(color: nb.mutedInk, fontWeight: FontWeight.w600)),
      ),
    );
  }
}

class _StoreItemCard extends StatelessWidget {
  final StoreItem item;
  final bool isOwned;
  final VoidCallback onTap;
  const _StoreItemCard({
    required this.item,
    required this.isOwned,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 150,
        decoration: BoxDecoration(
          color: nb.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: nb.border, width: 2),
          boxShadow: nb.cardShadow(),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                children: [
                  ClipRRect(
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(12)),
                    child: LocalAssetImage(
                      imageUrl: item.value,
                      fit: BoxFit.cover,
                      width: double.infinity,
                    ),
                  ),
                  if (isOwned)
                    Positioned.fill(
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.5),
                          borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(12)),
                        ),
                        child: const Center(
                          child: Icon(Icons.check_circle,
                              color: Colors.white, size: 32),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      color: nb.ink,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        item.currencyType == 'CRYSTALS'
                            ? Icons.auto_awesome_rounded
                            : Icons.diamond_rounded,
                        size: 14,
                        color: item.currencyType == 'CRYSTALS'
                            ? AppColors.accentPink
                            : AppColors.accentSky,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${item.price}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: nb.ink,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TitleCard extends StatelessWidget {
  final TitleModel title;
  final bool isOwned;
  final VoidCallback onTap;
  const _TitleCard({
    required this.title,
    required this.isOwned,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: nb.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: nb.border, width: 2),
          boxShadow: nb.cardShadow(),
        ),
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    title.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      color: nb.ink,
                    ),
                  ),
                  Row(
                    children: [
                      Icon(
                        isOwned
                            ? Icons.workspace_premium_rounded
                            : Icons.lock_outline_rounded,
                        size: 16,
                        color: isOwned ? AppColors.accentGold : nb.mutedInk,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        isOwned ? 'Desbloqueado' : 'Bloqueado',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: isOwned ? AppColors.accentGold : nb.mutedInk,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (isOwned)
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Center(
                    child:
                        Icon(Icons.check_circle, color: Colors.white, size: 32),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _CrystalPackCard extends StatelessWidget {
  final BillingProductSpec pack;
  const _CrystalPackCard({required this.pack});

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    return NeoCard(
      onTap: () => context
          .read<BillingService>()
          .buyProduct(pack.id, context.read<AuthProvider>()),
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [AppColors.accentPink, AppColors.accentGold],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: nb.border, width: 2),
              boxShadow: nb.cardShadow(color: AppColors.accentPink),
            ),
            child: const Icon(Icons.auto_awesome_rounded,
                color: Colors.white, size: 28),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${pack.totalCrystals} Cristais',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: nb.ink,
                  ),
                ),
                if (pack.bonus > 0)
                  Text(
                    '+ ${pack.bonus} bônus',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.accentMint,
                    ),
                  ),
              ],
            ),
          ),
          Text(
            pack.fallbackPrice,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: nb.ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _VipPlanCard extends StatelessWidget {
  final BillingProductSpec plan;
  const _VipPlanCard({required this.plan});

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    return NeoCard(
      onTap: () => context
          .read<BillingService>()
          .buyProduct(plan.id, context.read<AuthProvider>()),
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [AppColors.accentGold, AppColors.accentCoral],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: nb.border, width: 2),
              boxShadow: nb.cardShadow(color: AppColors.accentGold),
            ),
            child: const Icon(Icons.workspace_premium_rounded,
                color: Colors.white, size: 28),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  plan.title,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: nb.ink,
                  ),
                ),
                Text(
                  'Acesso VIP completo',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: nb.mutedInk,
                  ),
                ),
              ],
            ),
          ),
          Text(
            plan.fallbackPrice,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: nb.ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _ItemDetailSheet extends StatelessWidget {
  final StoreItem item;
  final bool isOwned;
  const _ItemDetailSheet({required this.item, required this.isOwned});

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, scrollController) => Container(
        decoration: BoxDecoration(
          color: nb.background,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border(top: BorderSide(color: nb.border, width: 2)),
        ),
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.only(top: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: nb.divider,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                controller: scrollController,
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 120,
                        height: 120,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: nb.border, width: 2),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(18),
                          child: LocalAssetImage(
                            imageUrl: item.value,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      item.name,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: nb.ink,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      item.type,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: nb.mutedInk,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          item.currencyType == 'CRYSTALS'
                              ? Icons.auto_awesome_rounded
                              : Icons.diamond_rounded,
                          size: 22,
                          color: item.currencyType == 'CRYSTALS'
                              ? AppColors.accentPink
                              : AppColors.accentSky,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${item.price}',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            color: nb.ink,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    if (isOwned)
                      NeoButton(
                        fullWidth: true,
                        label: 'JÁ POSSUÍDO',
                        variant: NeoButtonVariant.surface,
                        onPressed: () {},
                      )
                    else
                      NeoButton(
                        fullWidth: true,
                        label: 'COMPRAR AGORA',
                        variant: NeoButtonVariant.primary,
                        icon: Icons.shopping_cart_rounded,
                        onPressed: () {
                          Navigator.pop(context);
                          final store = context.read<StoreProvider>();
                          final storeItem = [
                            ...store.availableItems,
                            ...store.purchasedItems
                          ].firstWhere((i) => i.id == item.id,
                              orElse: () => item);
                          store.buyItem(storeItem);
                        },
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TitleDetailSheet extends StatelessWidget {
  final TitleModel title;
  final bool isOwned;
  const _TitleDetailSheet({required this.title, required this.isOwned});

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    return DraggableScrollableSheet(
      initialChildSize: 0.6,
      minChildSize: 0.4,
      maxChildSize: 0.8,
      builder: (context, scrollController) => Container(
        decoration: BoxDecoration(
          color: nb.background,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border(top: BorderSide(color: nb.border, width: 2)),
        ),
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.only(top: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: nb.divider,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                controller: scrollController,
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    const Icon(Icons.emoji_events_rounded,
                        size: 64, color: AppColors.accentGold),
                    const SizedBox(height: 16),
                    Text(
                      title.name,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        color: nb.ink,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      title.description,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: nb.mutedInk,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: nb.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: nb.border, width: 2),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            isOwned
                                ? Icons.workspace_premium_rounded
                                : Icons.lock_outline_rounded,
                            size: 32,
                            color: isOwned ? AppColors.accentGold : nb.mutedInk,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            isOwned
                                ? 'Título desbloqueado'
                                : 'Título bloqueado',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color:
                                  isOwned ? AppColors.accentGold : nb.mutedInk,
                            ),
                          ),
                          if (!isOwned) ...[
                            const SizedBox(height: 12),
                            Text(
                              'Condição: ${_getConditionText(title)}',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: nb.mutedInk,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    if (isOwned)
                      NeoButton(
                        fullWidth: true,
                        label: 'JÁ DESBLOQUEADO',
                        variant: NeoButtonVariant.surface,
                        onPressed: () {},
                      )
                    else
                      NeoButton(
                        fullWidth: true,
                        label: 'COMPLETAR DESAFIO',
                        variant: NeoButtonVariant.primary,
                        icon: Icons.flag_rounded,
                        onPressed: () {
                          Navigator.pop(context);
                        },
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getConditionText(TitleModel title) {
    switch (title.conditionType) {
      case 'GAMES_PLAYED':
        return 'Jogar ${title.conditionValue} partidas';
      case 'WIN_STREAK':
        return 'Vencer ${title.conditionValue} partidas seguidas';
      case 'PERFECT_GAME':
        return 'Acertar todas as questões em ${title.conditionValue} partidas';
      case 'LEVEL_REACHED':
        return 'Alcançar nível ${title.conditionValue}';
      case 'COINS_EARNED':
        return 'Ganhar ${title.conditionValue} moedas';
      case 'TOTAL_POINTS':
        return 'Acumular ${title.conditionValue} pontos totais';
      default:
        return title.description;
    }
  }
}

/// Wrapper para QuestsScreen - usa o corpo do QuestsScreen sem BottomNavigationBar
class _QuestsPageWrapper extends StatelessWidget {
  const _QuestsPageWrapper();

  @override
  Widget build(BuildContext context) {
    return const _QuestsScreenBody();
  }
}

/// Corpo do QuestsScreen sem BottomNavigationBar
class _QuestsScreenBody extends StatefulWidget {
  const _QuestsScreenBody();

  @override
  State<_QuestsScreenBody> createState() => _QuestsScreenBodyState();
}

class _QuestsScreenBodyState extends State<_QuestsScreenBody>
    with AutomaticKeepAliveClientMixin<_QuestsScreenBody> {
  @override
  bool get wantKeepAlive => true;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<MissionProvider>().fetchMissions();
      context.read<StoreProvider>().loadAllData();
    });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final nb = context.nb;
    return DefaultTabController(
      length: 4,
      child: NeoScaffold(
        appBar: NeoAppBar(
          showBack: false,
          title: 'Desafios & Títulos',
          actions: [
            IconButton(
              tooltip: 'Atualizar',
              icon: Icon(Icons.refresh_rounded, color: nb.ink),
              onPressed: () {
                context.read<MissionProvider>().fetchMissions();
                context.read<StoreProvider>().loadAllData();
              },
            ),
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
                indicatorColor: AppColors.accentPink,
                indicatorWeight: 3,
                labelColor: nb.ink,
                unselectedLabelColor: nb.mutedInk,
                labelStyle:
                    const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                unselectedLabelStyle:
                    const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                isScrollable: false,
                tabs: const [
                  Tab(text: 'Diárias'),
                  Tab(text: 'Mensais'),
                  Tab(text: 'Conquistas'),
                  Tab(text: 'Títulos'),
                ],
              ),
            ),
          ),
        ),
        body: Consumer<MissionProvider>(
          builder: (context, missionProvider, child) {
            if (missionProvider.isLoading && missionProvider.missions.isEmpty) {
              return const Center(child: LoadingLogo(size: 56));
            }

            if (missionProvider.error != null &&
                missionProvider.missions.isEmpty) {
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
                          size: 52,
                          iconSize: 28,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Erro ao carregar missões:\n${missionProvider.error}',
                          style: TextStyle(
                              color: nb.ink, fontWeight: FontWeight.w700),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        NeoButton(
                          label: 'Tentar Novamente',
                          icon: Icons.refresh_rounded,
                          onPressed: () => missionProvider.fetchMissions(),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }

            final missions = missionProvider.missions;
            final dailyMissions =
                missions.where((m) => m.type == 'DAILY').toList();
            final monthlyMissions =
                missions.where((m) => m.type == 'MONTHLY').toList();
            final achievementMissions =
                missions.where((m) => m.type == 'ACHIEVEMENT').toList();
            return TabBarView(
              children: [
                _MissionsList(missions: dailyMissions),
                _MissionsList(missions: monthlyMissions),
                _MissionsList(missions: achievementMissions),
                _TitlesList(),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _MissionsList extends StatelessWidget {
  final List<MissionModel> missions;
  const _MissionsList({required this.missions});

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    if (missions.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              NeoIconTile(
                icon: Icons.assignment_turned_in_outlined,
                backgroundColor: nb.surfaceAlt,
                iconColor: nb.mutedInk,
                size: 64,
                iconSize: 32,
              ),
              const SizedBox(height: 16),
              Text(
                'Nenhuma missão disponível',
                style: TextStyle(
                  color: nb.mutedInk,
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => context.read<MissionProvider>().fetchMissions(),
      color: AppColors.accentPink,
      backgroundColor: nb.surface,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: missions.length,
        itemBuilder: (context, index) {
          final mission = missions[index];
          return _MissionCard(mission: mission);
        },
      ),
    );
  }
}

class _MissionCard extends StatelessWidget {
  final MissionModel mission;
  const _MissionCard({required this.mission});

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    final progress = mission.targetValue > 0
        ? mission.currentValue / mission.targetValue
        : 0.0;
    final isCompleted = mission.isCompleted;
    final isClaimed = mission.rewardClaimed;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: NeoCard(
        padding: const EdgeInsets.all(16),
        backgroundColor: isClaimed ? nb.surfaceAlt : nb.surface,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        mission.title,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: isClaimed ? nb.mutedInk : nb.ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        mission.description,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: nb.mutedInk,
                        ),
                      ),
                    ],
                  ),
                ),
                if (isClaimed)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.accentMint,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: nb.border, width: 1.5),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.check_circle_rounded,
                            size: 14, color: Colors.white),
                        const SizedBox(width: 4),
                        Text(
                          'Resgatado',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  )
                else if (isCompleted)
                  NeoPill(
                    label: 'Resgatar',
                    icon: Icons.redeem_rounded,
                    backgroundColor: AppColors.accentGold,
                    textColor: AppColors.onBrightInk,
                    onTap: () =>
                        context.read<MissionProvider>().claimReward(mission.id),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Progresso',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: nb.mutedInk,
                            ),
                          ),
                          Text(
                            '${mission.currentValue}/${mission.targetValue}',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                              color: nb.ink,
                              fontFeatures: const [
                                FontFeature.tabularFigures()
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      LinearProgressIndicator(
                        value: progress.clamp(0.0, 1.0),
                        minHeight: 8,
                        borderRadius: BorderRadius.circular(4),
                        backgroundColor: nb.surfaceAlt,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          isClaimed
                              ? AppColors.accentMint
                              : AppColors.accentPink,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Column(
                  children: [
                    Row(
                      children: [
                        Icon(Icons.diamond_rounded,
                            size: 16, color: AppColors.accentSky),
                        const SizedBox(width: 4),
                        Text(
                          '${mission.rewardCoins}',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                            color: nb.ink,
                          ),
                        ),
                      ],
                    ),
                    if (mission.rewardItemId != null &&
                        mission.rewardItemType == 'CRYSTALS' &&
                        mission.rewardItemValue != null)
                      Row(
                        children: [
                          Icon(Icons.auto_awesome_rounded,
                              size: 16, color: AppColors.accentPink),
                          const SizedBox(width: 4),
                          Text(
                            mission.rewardItemValue!,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                              color: nb.ink,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TitlesList extends StatelessWidget {
  const _TitlesList();

  @override
  Widget build(BuildContext context) {
    return Consumer<StoreProvider>(
      builder: (context, storeProvider, child) {
        final nb = context.nb;
        final titles = storeProvider.availableTitles;
        if (titles.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  NeoIconTile(
                    icon: Icons.emoji_events_outlined,
                    backgroundColor: nb.surfaceAlt,
                    iconColor: nb.mutedInk,
                    size: 64,
                    iconSize: 32,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Nenhum título disponível',
                    style: TextStyle(
                      color: nb.mutedInk,
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),
          );
        }
        return GridView.builder(
          padding: const EdgeInsets.all(16),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.1,
          ),
          itemCount: titles.length,
          itemBuilder: (context, index) {
            final title = titles[index];
            final isOwned =
                storeProvider.earnedTitles.any((e) => e.id == title.id);
            return _TitleCard(
              title: title,
              isOwned: isOwned,
              onTap: () {
                showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  builder: (context) =>
                      _TitleDetailSheet(title: title, isOwned: isOwned),
                );
              },
            );
          },
        );
      },
    );
  }
}
