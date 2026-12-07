import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../providers/game/game_provider.dart';
import '../../providers/core/auth_provider.dart';
import '../../providers/game/room_provider.dart';
import '../../models/game_model.dart';
import '../../models/room_model.dart';
import '../../providers/core/websocket_provider.dart';
import '../../providers/economy/season_provider.dart';
import '../../providers/economy/store_provider.dart';
import '../../config/api_config.dart';
import '../../services/api_service.dart';
import '../../services/ad_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/neo_brutal_theme.dart';
import '../../utils/format_utils.dart';
import '../../widgets/core/loading_logo.dart';
import '../../widgets/neo/neo_widgets.dart';
import '../../widgets/profile/cosmetic_avatar.dart';
import '../../widgets/economy/vip_badge_widget.dart';
import './team_details_screen.dart';

class QuizResultsScreen extends StatefulWidget {
  const QuizResultsScreen({super.key});

  @override
  State<QuizResultsScreen> createState() => _QuizResultsScreenState();
}

class _QuizResultsScreenState extends State<QuizResultsScreen>
    with TickerProviderStateMixin {
  late AnimationController _scaleController;
  late AnimationController _slideController;
  late Animation<double> _scaleAnimation;
  late Animation<Offset> _slideAnimation;

  Map<String, dynamic> _results = {};
  double _accuracy = 0.0;
  String _performance = '';
  Color _performanceColor = Colors.white;
  bool _loadingLeaderboard = true;
  bool _leaderboardError = false;
  List<LeaderboardEntry> _finalLeaderboard = [];
  LeaderboardEntry? _myEntry;
  String? _gameId;

  @override
  void initState() {
    super.initState();
    
    _scaleController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    
    _slideController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _scaleController,
      curve: Curves.elasticOut,
    ));

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0.0, 1.0),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _slideController,
      curve: Curves.easeOutBack,
    ));

    // Iniciar animações
    _scaleController.forward();
    Future.delayed(const Duration(milliseconds: 200), () {
      _slideController.forward();
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final wsProv = Provider.of<WebSocketProvider>(context, listen: false);
      wsProv.addListener(_onWebSocketEvent);
      final storeProv = Provider.of<StoreProvider>(context, listen: false);
      storeProv.loadAllData();
      final isVip =
          Provider.of<AuthProvider>(context, listen: false).currentUser?.isVip ??
              false;
      Provider.of<AdService>(context, listen: false)
          .showInterstitialAfterMatch(isVip: isVip);
    });
  }

  bool _isWaitingRematchResponse = false;
  bool _isShowingRematchDialog = false;

  void _onWebSocketEvent() {
    if (!mounted) return;
    final wsProv = Provider.of<WebSocketProvider>(context, listen: false);
    
    if (wsProv.returnToLobbyEvent) {
      wsProv.clearReturnToLobbyEvent();
      // Se estivesse com diálogo de revanche aberto, fecha
      if (_isShowingRematchDialog) {
        Navigator.of(context).pop();
        _isShowingRematchDialog = false;
      }
      _navigateBackToLobby();
    }
    
    if (wsProv.rematchRequesterName != null) {
      final requesterName = wsProv.rematchRequesterName!;
      wsProv.clearRematchRequestEvent();
      
      final auth = Provider.of<AuthProvider>(context, listen: false);
      if (requesterName != auth.currentUser?.username) {
        _showRematchDialog(requesterName);
      }
    }
  }

  void _showRematchDialog(String requesterName) {
    if (_isShowingRematchDialog) return;
    _isShowingRematchDialog = true;
    
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Pedido de Revanche'),
        content: Text('O jogador $requesterName marcou uma revanche! Deseja jogar novamente?'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              _isShowingRematchDialog = false;
            },
            child: const Text('Recusar'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(context).pop();
              _isShowingRematchDialog = false;
              
              final auth = Provider.of<AuthProvider>(context, listen: false);
              final roomProv = Provider.of<RoomProvider>(context, listen: false);
              // Como aceitei, aciono o playAgain para todos voltarem pro lobby
              await roomProv.playAgain(auth.currentUser?.id ?? '');
            },
            child: const Text('Aceitar'),
          ),
        ],
      ),
    ).then((_) {
      _isShowingRematchDialog = false;
    });
  }

  void _navigateBackToLobby() {
    final roomProv = Provider.of<RoomProvider>(context, listen: false);
    final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    final isSeason = args?['isSeason'] == true;
    final isPractice = args?['isPractice'] == true;
    final isSolo = args?['isSolo'] == true || roomProv.currentRoom?.gameMode == GameMode.CLASSIC;
    final isTeamMode = !isSolo && roomProv.currentRoom?.gameMode == GameMode.TEAM;
    final isDuelMode = roomProv.currentRoom?.gameMode == GameMode.DUEL;
    final isKahootMode = roomProv.currentRoom?.gameMode == GameMode.KAHOOT;
    final isClassicRoom = roomProv.currentRoom?.gameMode == GameMode.CLASSIC;

    String route = '/menu';
    if (isSeason) {
      route = '/season-map';
    } else if (isPractice) {
      // Mantém o Modo Livre na pilha para que o botão Voltar da seleção
      // de categoria tenha um destino válido.
      Navigator.pushNamedAndRemoveUntil(
        context,
        '/solo-setup',
        ModalRoute.withName('/free-mode'),
      );
      return;
    } else if (isSolo) route = '/solo-map';
    else if (isTeamMode || isClassicRoom) route = '/team-lobby';
    else if (isDuelMode) route = '/duel-lobby';
    else if (isKahootMode) route = '/kahoot-lobby';

    Navigator.pushNamedAndRemoveUntil(
      context,
      route,
      (route) => false,
    );
  }


  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    
    // Recebe os resultados
    final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    if (args != null && _gameId == null) {
      _results = args;
      _calculatePerformance();
      _gameId = args['gameId']?.toString();
      _loadFinalLeaderboard();
      
      // Atualizar o perfil do utilizador para refletir moedas, xp e elo ganhos
      Provider.of<AuthProvider>(context, listen: false).refreshUser();
      
      // Conceder PTs da temporada se vencer a partida
      if (args['isSeason'] == true && _accuracy >= 50.0) {
        final auth = Provider.of<AuthProvider>(context, listen: false);
        final seasonProv = Provider.of<SeasonProvider>(context, listen: false);
        final levelNumber = args['levelNumber'] as int?;
        final currentSeasonLevel = seasonProv.seasonData?.currentLevel ?? 1;

        // Se for fase já concluída anteriormente: +10 pts de treino. Se for a fase atual: +100 pts (First Clear).
        final isReplay = (levelNumber != null && levelNumber < currentSeasonLevel);
        final pointsToAdd = isReplay ? 10 : 100;

        final userId = auth.currentUser?.id;
        if (userId != null) {
          seasonProv.addPoints(userId, pointsToAdd);
        }
      }
    }
  }

  Future<void> _loadFinalLeaderboard() async {
    if (_gameId == null) {
      setState(() { _loadingLeaderboard = false; });
      return;
    }
    try {
      final gp = Provider.of<GameProvider>(context, listen: false);
      await gp.loadFinalLeaderboard(_gameId!);
      final auth = Provider.of<AuthProvider>(context, listen: false);
      final userId = auth.currentUser?.id;
      final list = gp.leaderboard;
      LeaderboardEntry? me;
      if (userId != null) {
        me = list.where((e) => e.userId == userId).isNotEmpty
            ? list.firstWhere((e) => e.userId == userId)
            : null;
      }
      setState(() {
        _finalLeaderboard = list;
        _myEntry = me;
        if (me != null) {
          _results['coinsEarned'] = me.coinsEarned;
          _results['xpEarned'] = me.xpEarned;
        }
        _loadingLeaderboard = false;
      });
    } catch (e) {
      setState(() { _leaderboardError = true; _loadingLeaderboard = false; });
    }
  }

  void _calculatePerformance() {
    final correctAnswers = _results['correctAnswers'] ?? 0;
    final totalQuestions = _results['totalQuestions'] ?? 1;
    _accuracy = (correctAnswers / totalQuestions) * 100;

    if (_accuracy >= 80) {
      _performance = 'Excelente!';
      _performanceColor = AppColors.accentMint;
    } else if (_accuracy >= 60) {
      _performance = 'Muito Bom!';
      _performanceColor = AppColors.accentSky;
    } else if (_accuracy >= 40) {
      _performance = 'Bom!';
      _performanceColor = AppColors.accentGold;
    } else {
      _performance = 'Continue Tentando!';
      _performanceColor = AppColors.accentCoral;
    }
  }

  @override
  void dispose() {
    _scaleController.dispose();
    _slideController.dispose();
    final wsProv = Provider.of<WebSocketProvider>(context, listen: false);
    wsProv.removeListener(_onWebSocketEvent);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 600;
    final roomProv = Provider.of<RoomProvider>(context, listen: false);
    final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    final isSeason = args?['isSeason'] == true;
    final isSolo = args?['isSolo'] == true || roomProv.currentRoom?.gameMode == GameMode.CLASSIC;
    final isTeamMode = !isSolo && roomProv.currentRoom?.gameMode == GameMode.TEAM;
    final isDuelMode = roomProv.currentRoom?.gameMode == GameMode.DUEL;
    final isKahootMode = roomProv.currentRoom?.gameMode == GameMode.KAHOOT;

    return NeoScaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(isSmallScreen ? 16 : 24),
          child: Column(
            children: [
              SizedBox(height: isSmallScreen ? 10 : 20),
              if (isDuelMode || isKahootMode || (!isSolo && !isSeason && _finalLeaderboard.isNotEmpty))
                ScaleTransition(
                  scale: _scaleAnimation,
                  child: _buildWinnerBanner(isSmallScreen),
                )
              else
                ScaleTransition(
                  scale: _scaleAnimation,
                  child: _buildSoloBanner(isSmallScreen),
                ),
              SizedBox(height: isSmallScreen ? 20 : 28),
              if (isTeamMode) ...[
                SlideTransition(
                  position: _slideAnimation,
                  child: _buildTeamResultsCard(isSmallScreen),
                ),
                SizedBox(height: isSmallScreen ? 18 : 24),
              ],
              if (isDuelMode) ...[
                SlideTransition(
                  position: _slideAnimation,
                  child: _buildDuelResultsCard(isSmallScreen),
                ),
                SizedBox(height: isSmallScreen ? 18 : 24),
              ],
              if (isKahootMode) ...[
                SlideTransition(
                  position: _slideAnimation,
                  child: _buildFinalLeaderboardSection(isSmallScreen),
                ),
                SizedBox(height: isSmallScreen ? 18 : 24),
              ],
              SlideTransition(
                position: _slideAnimation,
                child: _buildMainResultsCard(isSmallScreen, args),
              ),
              SizedBox(height: isSmallScreen ? 18 : 24),
              if (_results['isBossLevel'] == true) ...[
                SlideTransition(
                  position: _slideAnimation,
                  child: _buildBossResultSection(isSmallScreen),
                ),
                SizedBox(height: isSmallScreen ? 18 : 24),
              ],
              SlideTransition(
                position: _slideAnimation,
                child: _buildDetailedStats(isSmallScreen),
              ),
              SizedBox(height: isSmallScreen ? 18 : 24),
              SlideTransition(
                position: _slideAnimation,
                child: _buildAccuracyChart(isSmallScreen),
              ),
              SizedBox(height: isSmallScreen ? 18 : 24),
              if (!isKahootMode && !isSolo && !isDuelMode) ...[
                SlideTransition(
                  position: _slideAnimation,
                  child: _buildFinalLeaderboardSection(isSmallScreen),
                ),
                SizedBox(height: isSmallScreen ? 20 : 28),
              ],
              _buildActionButtons(isSmallScreen, isTeamMode, isSolo, isDuelMode, isKahootMode),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBannerContainer({
    required Color borderColor,
    required String? resolvedBanner,
    required Widget child,
  }) {
    final nb = context.nb;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: nb.heroBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor, width: 2.5),
        boxShadow: nb.cardShadow(),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Stack(
          children: [
            if (resolvedBanner != null)
              Positioned.fill(
                child: CachedNetworkImage(
                  imageUrl: resolvedBanner,
                  httpHeaders: ApiService.token != null
                      ? {'Authorization': 'Bearer ${ApiService.token}'}
                      : null,
                  fit: BoxFit.cover,
                  color: Colors.black.withValues(alpha: 0.62),
                  colorBlendMode: BlendMode.darken,
                  placeholder: (_, __) => Container(color: nb.heroBg),
                  errorWidget: (_, __, ___) => const SizedBox.shrink(),
                ),
              ),
            child,
          ],
        ),
      ),
    );
  }

  Widget _buildWinnerBanner(bool isSmallScreen) {
    if (_loadingLeaderboard || _leaderboardError || _finalLeaderboard.isEmpty) {
      return const SizedBox.shrink();
    }

    final nb = context.nb;
    final authProvider = context.watch<AuthProvider>();
    final currentUser = authProvider.currentUser;
    final storeProvider = context.watch<StoreProvider>();

    final player1 = _finalLeaderboard[0];
    final player2 = _finalLeaderboard.length > 1 ? _finalLeaderboard[1] : null;

    LeaderboardEntry? winner;
    if (player2 == null || player1.score > player2.score) {
      winner = player1;
    } else if (player2.score > player1.score) {
      winner = player2;
    }

    if (winner == null) {
      final bannerUrl = storeProvider.getBannerUrl(currentUser?.activeBannerId);
      final resolvedBanner = ApiConfig.resolveAssetUrl(bannerUrl);
      final p1Name = FormatUtils.formatPublicUsername(player1.username);
      final p2Name = player2 != null ? FormatUtils.formatPublicUsername(player2.username) : '';

      return _buildBannerContainer(
        borderColor: AppColors.accentGold,
        resolvedBanner: resolvedBanner,
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: isSmallScreen ? 26 : 34, horizontal: 16),
          child: Column(
            children: [
              const NeoPill(
                label: 'EMPATE!',
                icon: Icons.handshake_rounded,
                backgroundColor: AppColors.accentGold,
                textColor: AppColors.onBrightInk,
                iconColor: AppColors.onBrightInk,
                fontSize: 16,
                padding: EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              ),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CosmeticAvatar(
                    radius: isSmallScreen ? 34 : 44,
                    avatarUrl: player1.avatar,
                    username: p1Name,
                    activeAvatarId: player1.activeAvatarId,
                    activeFrameId: player1.activeFrameId,
                    isVip: player1.isVip,
                  ),
                  if (player2 != null) ...[
                    const SizedBox(width: 20),
                    CosmeticAvatar(
                      radius: isSmallScreen ? 34 : 44,
                      avatarUrl: player2.avatar,
                      username: p2Name,
                      activeAvatarId: player2.activeAvatarId,
                      activeFrameId: player2.activeFrameId,
                      isVip: player2.isVip,
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      );
    }

    final isWinner = currentUser != null &&
        (winner.userId == currentUser.id ||
            winner.username.trim().toLowerCase() == currentUser.username.trim().toLowerCase());

    final bannerId = winner.activeBannerId ?? (isWinner ? currentUser.activeBannerId : null);
    final bannerUrl = storeProvider.getBannerUrl(bannerId) ??
        (isWinner ? storeProvider.getBannerUrl(currentUser.activeBannerId) : null);
    final resolvedBanner = ApiConfig.resolveAssetUrl(bannerUrl);
    final primaryInk = resolvedBanner != null ? Colors.white : nb.ink;
    final secondaryInk = resolvedBanner != null ? Colors.white70 : nb.mutedInk;
    final winnerName = FormatUtils.formatPublicUsername(winner.username);
    final mainStatusText = isWinner ? 'VOCÊ É O VENCEDOR!' : 'VENCEDOR';

    return _buildBannerContainer(
      borderColor: AppColors.accentMint,
      resolvedBanner: resolvedBanner,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: isSmallScreen ? 26 : 36, horizontal: 16),
        child: SizedBox(
          width: double.infinity,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const NeoIconTile(
                icon: Icons.emoji_events_rounded,
                backgroundColor: AppColors.accentGold,
                size: 46,
                iconSize: 24,
              ),
              const SizedBox(height: 12),
              CosmeticAvatar(
                radius: isSmallScreen ? 46 : 60,
                avatarUrl: winner.avatar,
                username: winnerName,
                activeAvatarId: winner.activeAvatarId,
                activeFrameId: winner.activeFrameId,
                isVip: winner.isVip,
              ),
              const SizedBox(height: 14),
              VipUsernameText(
                username: winnerName,
                isVip: winner.isVip,
                style: TextStyle(
                  fontSize: isSmallScreen ? 22 : 28,
                  fontWeight: FontWeight.w800,
                  color: primaryInk,
                ),
              ),
              const SizedBox(height: 10),
              NeoPill(
                label: mainStatusText,
                backgroundColor: AppColors.accentMint,
                textColor: AppColors.onBrightInk,
                fontSize: isSmallScreen ? 14 : 16,
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              ),
              if (isWinner) ...[
                const SizedBox(height: 8),
                Text(
                  'Parabéns pela grande vitória!',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: secondaryInk,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSoloBanner(bool isSmallScreen) {
    final nb = context.nb;
    final authProvider = context.watch<AuthProvider>();
    final user = authProvider.currentUser;
    if (user == null) return const SizedBox.shrink();

    final storeProvider = context.watch<StoreProvider>();
    final bannerUrl = storeProvider.getBannerUrl(user.activeBannerId);
    final resolvedBanner = ApiConfig.resolveAssetUrl(bannerUrl);
    final primaryInk = resolvedBanner != null ? Colors.white : nb.ink;
    final secondaryInk = resolvedBanner != null ? Colors.white70 : nb.mutedInk;

    final isSuccess = _accuracy >= 50.0;
    final statusBadgeColor = isSuccess ? _performanceColor : AppColors.accentCoral;
    final mainStatusText = isSuccess ? 'EXCELENTE PARTIDA!' : 'OPS! ATÉ A PRÓXIMA...';
    final statusIcon = _accuracy >= 80
        ? Icons.emoji_events_rounded
        : isSuccess
            ? Icons.thumb_up_rounded
            : Icons.refresh_rounded;
    final displayName = FormatUtils.formatPublicUsername(user.username);

    return _buildBannerContainer(
      borderColor: statusBadgeColor,
      resolvedBanner: resolvedBanner,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: isSmallScreen ? 26 : 36, horizontal: 16),
        child: SizedBox(
          width: double.infinity,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              NeoIconTile(
                icon: statusIcon,
                backgroundColor: statusBadgeColor,
                size: 46,
                iconSize: 24,
              ),
              const SizedBox(height: 12),
              CosmeticAvatar(
                radius: isSmallScreen ? 46 : 60,
                avatarUrl: user.avatar,
                username: displayName,
                activeAvatarId: user.activeAvatarId,
                activeFrameId: user.activeFrameId,
                isVip: user.isVip,
              ),
              const SizedBox(height: 14),
              VipUsernameText(
                username: displayName,
                isVip: user.isVip,
                style: TextStyle(
                  fontSize: isSmallScreen ? 22 : 28,
                  fontWeight: FontWeight.w800,
                  color: primaryInk,
                ),
              ),
              const SizedBox(height: 10),
              NeoPill(
                label: mainStatusText,
                backgroundColor: statusBadgeColor,
                textColor: AppColors.onBrightInk,
                fontSize: isSmallScreen ? 14 : 16,
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              ),
              const SizedBox(height: 8),
              Text(
                _performance,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: secondaryInk,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }


  Widget _buildTeamResultsCard(bool isSmallScreen) {
    final nb = context.nb;
    if (_loadingLeaderboard) {
      return NeoCard(
        backgroundColor: nb.surface,
        padding: EdgeInsets.all(isSmallScreen ? 20 : 28),
        child: const Center(child: LoadingLogo(size: 48)),
      );
    }

    if (_leaderboardError || _finalLeaderboard.isEmpty) {
      return const SizedBox.shrink();
    }

    Color colorForTeam(TeamColor t) {
      switch (t) {
        case TeamColor.RED:
          return AppColors.accentCoral;
        case TeamColor.BLUE:
          return AppColors.accentSky;
        case TeamColor.GREEN:
          return AppColors.accentMint;
        case TeamColor.YELLOW:
          return AppColors.accentGold;
        case TeamColor.PURPLE:
          return const Color(0xFF9B5DE5);
        case TeamColor.ORANGE:
          return const Color(0xFFFF8C42);
      }
    }

    final Map<TeamColor, int> teamScores = {};
    for (final entry in _finalLeaderboard) {
      if (entry.team != null) {
        teamScores[entry.team!] = (teamScores[entry.team!] ?? 0) + entry.score;
      }
    }

    if (teamScores.isEmpty) {
      return const SizedBox.shrink();
    }

    final sortedTeams = teamScores.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final topScore = sortedTeams.first.value;
    final totalScore = sortedTeams.fold<int>(0, (sum, e) => sum + e.value);
    if (totalScore == 0) {
      return const SizedBox.shrink();
    }

    final isDraw = sortedTeams.length > 1 && sortedTeams[1].value == topScore;
    final TeamColor? winningTeam = isDraw ? null : sortedTeams.first.key;
    final String winnerText = isDraw
        ? 'Empate!'
        : 'Vitória da ${winningTeam!.displayName.toUpperCase()}!';
    final Color winnerColor =
        isDraw ? AppColors.accentGold : colorForTeam(winningTeam!);

    final winningMembers = winningTeam != null
        ? _finalLeaderboard.where((e) => e.team == winningTeam).toList()
        : <LeaderboardEntry>[];

    return NeoCard(
      backgroundColor: nb.surface,
      borderColor: winnerColor,
      borderWidth: 2.5,
      padding: EdgeInsets.all(isSmallScreen ? 18 : 24),
      child: Column(
        children: [
          NeoPill(
            label: winnerText,
            icon: Icons.emoji_events_rounded,
            backgroundColor: winnerColor,
            textColor: AppColors.onBrightInk,
            iconColor: AppColors.onBrightInk,
            fontSize: isSmallScreen ? 14 : 16,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          ),
          if (winningMembers.isNotEmpty) ...[
            const SizedBox(height: 18),
            Wrap(
              spacing: 14,
              runSpacing: 14,
              alignment: WrapAlignment.center,
              children: winningMembers.map((member) {
                final name = FormatUtils.formatPublicUsername(member.username);
                return Column(
                  children: [
                    CosmeticAvatar(
                      radius: isSmallScreen ? 24 : 32,
                      avatarUrl: member.avatar,
                      username: name,
                      activeAvatarId: member.activeAvatarId,
                      activeFrameId: member.activeFrameId,
                      isVip: member.isVip,
                    ),
                    const SizedBox(height: 6),
                    VipUsernameText(
                      username: name,
                      isVip: member.isVip,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: nb.ink,
                      ),
                    ),
                  ],
                );
              }).toList(),
            ),
          ],
          const SizedBox(height: 20),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: sortedTeams.asMap().entries.map((item) {
              final rank = item.key + 1;
              final team = item.value.key;
              final score = item.value.value;
              return NeoPill(
                label: '${rank}º ${team.displayName.replaceFirst('Equipa ', '')}: $score PTS',
                backgroundColor: colorForTeam(team),
                textColor: AppColors.onBrightInk,
                tabularNumbers: true,
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          Container(
            height: 18,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: nb.border, width: 2),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Row(
                children: sortedTeams.map((entry) {
                  final flex = ((entry.value / totalScore) * 100).round().clamp(1, 100);
                  return Expanded(
                    flex: flex,
                    child: Container(color: colorForTeam(entry.key)),
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDuelResultsCard(bool isSmallScreen) {
    final nb = context.nb;
    if (_loadingLeaderboard) {
      return NeoCard(
        backgroundColor: nb.surface,
        padding: EdgeInsets.all(isSmallScreen ? 20 : 28),
        child: const Center(child: LoadingLogo(size: 48)),
      );
    }

    if (_leaderboardError || _finalLeaderboard.isEmpty) {
      return const SizedBox.shrink();
    }

    final player1 = _finalLeaderboard.isNotEmpty ? _finalLeaderboard[0] : null;
    final player2 = _finalLeaderboard.length > 1 ? _finalLeaderboard[1] : null;
    if (player1 == null) return const SizedBox.shrink();

    final currentUsername = Provider.of<AuthProvider>(context, listen: false).currentUser?.username;
    final p1Name = FormatUtils.formatPublicUsername(player1.username);
    final p2Name = player2 != null ? FormatUtils.formatPublicUsername(player2.username) : '';

    String winnerText;
    Color winnerColor;
    if (player2 == null) {
      final isMe = currentUsername != null && currentUsername == player1.username;
      winnerText = isMe ? 'Você é o Vencedor!' : 'Vencedor: $p1Name';
      winnerColor = AppColors.accentMint;
    } else if (player1.score > player2.score) {
      if (currentUsername != null && currentUsername == player1.username) {
        winnerText = 'Você é o Vencedor!';
        winnerColor = AppColors.accentMint;
      } else if (currentUsername != null && currentUsername == player2.username) {
        winnerText = 'Ops! Até à próxima...';
        winnerColor = AppColors.accentCoral;
      } else {
        winnerText = 'Vencedor: $p1Name!';
        winnerColor = AppColors.accentMint;
      }
    } else if (player2.score > player1.score) {
      if (currentUsername != null && currentUsername == player2.username) {
        winnerText = 'Você é o Vencedor!';
        winnerColor = AppColors.accentMint;
      } else if (currentUsername != null && currentUsername == player1.username) {
        winnerText = 'Ops! Até à próxima...';
        winnerColor = AppColors.accentCoral;
      } else {
        winnerText = 'Vencedor: $p2Name!';
        winnerColor = AppColors.accentMint;
      }
    } else {
      winnerText = 'Empate!';
      winnerColor = AppColors.accentGold;
    }

    return NeoCard(
      backgroundColor: nb.surface,
      borderColor: winnerColor,
      borderWidth: 2.5,
      padding: EdgeInsets.all(isSmallScreen ? 18 : 24),
      child: Column(
        children: [
          NeoPill(
            label: winnerText,
            icon: Icons.emoji_events_rounded,
            backgroundColor: winnerColor,
            textColor: AppColors.onBrightInk,
            iconColor: AppColors.onBrightInk,
            fontSize: isSmallScreen ? 14 : 16,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          ),
          if (player2 != null) ...[
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: Column(
                    children: [
                      VipUsernameText(
                        username: p1Name,
                        isVip: player1.isVip,
                        style: TextStyle(
                          color: nb.ink,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      NeoPill(
                        label: '${player1.score} PTS',
                        backgroundColor: player1.score >= player2.score
                            ? AppColors.accentMint
                            : AppColors.accentCoral,
                        textColor: AppColors.onBrightInk,
                        tabularNumbers: true,
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    'VS',
                    style: TextStyle(
                      color: nb.mutedInk,
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
                Expanded(
                  child: Column(
                    children: [
                      VipUsernameText(
                        username: p2Name,
                        isVip: player2.isVip,
                        style: TextStyle(
                          color: nb.ink,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      NeoPill(
                        label: '${player2.score} PTS',
                        backgroundColor: player2.score >= player1.score
                            ? AppColors.accentMint
                            : AppColors.accentCoral,
                        textColor: AppColors.onBrightInk,
                        tabularNumbers: true,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildFinalLeaderboardSection(bool isSmallScreen) {
    final nb = context.nb;
    if (_loadingLeaderboard) {
      return NeoCard(
        backgroundColor: nb.surface,
        padding: EdgeInsets.all(isSmallScreen ? 16 : 20),
        child: Row(
          children: [
            const LoadingLogo(size: 28),
            const SizedBox(width: 12),
            Text(
              'Carregando ranking final...',
              style: TextStyle(color: nb.mutedInk, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      );
    }
    if (_leaderboardError) {
      return _simpleInfoCard(
        'Não foi possível carregar o ranking final.',
        Icons.error_outline_rounded,
        AppColors.accentCoral,
        isSmallScreen,
      );
    }
    if (_finalLeaderboard.isEmpty) {
      return _simpleInfoCard(
        'Ranking indisponível.',
        Icons.info_outline_rounded,
        AppColors.accentSky,
        isSmallScreen,
      );
    }

    return NeoCard(
      backgroundColor: nb.surface,
      padding: EdgeInsets.all(isSmallScreen ? 16 : 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const NeoIconTile(
                icon: Icons.leaderboard_rounded,
                backgroundColor: AppColors.accentGold,
                size: 36,
                iconSize: 20,
              ),
              const SizedBox(width: 10),
              Text(
                'Ranking Final',
                style: TextStyle(
                  color: nb.ink,
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ..._finalLeaderboard.map(
            (e) => _buildLeaderboardRow(
              e,
              isSmallScreen,
              highlight: _myEntry != null && _myEntry!.userId == e.userId,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLeaderboardRow(
    LeaderboardEntry entry,
    bool isSmallScreen, {
    bool highlight = false,
    bool isPlayerRow = false,
  }) {
    final nb = context.nb;
    final displayName = FormatUtils.formatPublicUsername(entry.username);
    final Color rankColor = switch (entry.position) {
      1 => AppColors.accentGold,
      2 => nb.surfaceAlt,
      3 => AppColors.accentCoral,
      _ => nb.surface,
    };

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: EdgeInsets.symmetric(
        horizontal: 12,
        vertical: isSmallScreen ? 8 : 10,
      ),
      decoration: BoxDecoration(
        color: highlight ? nb.pillPink : nb.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: highlight ? AppColors.accentPink : nb.border,
          width: highlight ? 2 : 1.5,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 26,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: rankColor,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: nb.border, width: 1.5),
            ),
            child: Text(
              '#${entry.position}',
              style: TextStyle(
                color: (entry.position == 1 || entry.position == 3)
                    ? AppColors.onBrightInk
                    : nb.ink,
                fontSize: 11,
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: isPlayerRow
                ? Text(
                    'Você',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: nb.ink,
                      fontSize: isSmallScreen ? 13 : 14,
                      fontWeight: FontWeight.w800,
                    ),
                  )
                : VipUsernameText(
                    username: displayName,
                    isVip: entry.isVip,
                    style: TextStyle(
                      color: nb.ink,
                      fontSize: isSmallScreen ? 13 : 14,
                      fontWeight: highlight ? FontWeight.w800 : FontWeight.w600,
                    ),
                  ),
          ),
          const SizedBox(width: 10),
          Text(
            '${entry.score} pts',
            style: TextStyle(
              color: nb.ink,
              fontSize: isSmallScreen ? 12 : 14,
              fontWeight: FontWeight.w800,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(width: 10),
          Text(
            '${entry.correctAnswers}/${entry.totalAnswers}',
            style: TextStyle(
              color: nb.mutedInk,
              fontSize: isSmallScreen ? 11 : 12,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }

  Widget _simpleInfoCard(
    String text,
    IconData icon,
    Color color,
    bool isSmallScreen,
  ) {
    final nb = context.nb;
    return NeoCard(
      backgroundColor: nb.surface,
      padding: EdgeInsets.all(isSmallScreen ? 14 : 18),
      child: Row(
        children: [
          NeoIconTile(
            icon: icon,
            backgroundColor: color,
            size: 36,
            iconSize: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: nb.ink,
                fontSize: isSmallScreen ? 13 : 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMainResultsCard(bool isSmallScreen, Map<String, dynamic>? args) {
    final nb = context.nb;
    final correctAnswers = _results['correctAnswers'] ?? 0;
    final totalQuestions = _results['totalQuestions'] ?? 1;
    final totalPoints = _results['totalPoints'] ?? 0;

    return NeoCard(
      backgroundColor: nb.surface,
      padding: EdgeInsets.all(isSmallScreen ? 18 : 24),
      child: Column(
        children: [
          Text(
            'Desempenho Individual',
            style: TextStyle(
              fontSize: isSmallScreen ? 16 : 18,
              fontWeight: FontWeight.w800,
              color: nb.ink,
            ),
          ),
          SizedBox(height: isSmallScreen ? 14 : 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '$correctAnswers',
                style: TextStyle(
                  fontSize: isSmallScreen ? 46 : 60,
                  fontWeight: FontWeight.w800,
                  color: _performanceColor,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              Text(
                '/$totalQuestions',
                style: TextStyle(
                  fontSize: isSmallScreen ? 22 : 28,
                  fontWeight: FontWeight.w700,
                  color: nb.mutedInk,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Respostas Corretas',
            style: TextStyle(
              fontSize: isSmallScreen ? 14 : 16,
              color: nb.mutedInk,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            decoration: BoxDecoration(
              color: nb.background,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: nb.border, width: 2),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const NeoIconTile(
                  icon: Icons.stars_rounded,
                  backgroundColor: AppColors.accentGold,
                  size: 32,
                  iconSize: 18,
                ),
                const SizedBox(width: 10),
                Text(
                  '$totalPoints Pts',
                  style: TextStyle(
                    fontSize: isSmallScreen ? 22 : 26,
                    fontWeight: FontWeight.w800,
                    color: nb.ink,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          if (args?['isSeason'] == true) ...[
            const SizedBox(height: 16),
            Builder(
              builder: (ctx) {
                final seasonProv = Provider.of<SeasonProvider>(ctx, listen: false);
                final levelNumber = args?['levelNumber'] as int?;
                final currentSeasonLevel = seasonProv.seasonData?.currentLevel ?? 1;
                final isReplay = (levelNumber != null && levelNumber < currentSeasonLevel);

                return NeoPill(
                  label: isReplay
                      ? '+10 PTS DA TEMPORADA (TREINO)'
                      : '+100 PTS DA TEMPORADA!',
                  icon: Icons.workspace_premium_rounded,
                  backgroundColor: AppColors.accentGold,
                  textColor: AppColors.onBrightInk,
                  iconColor: AppColors.onBrightInk,
                  fontSize: 12,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                );
              },
            ),
          ],
          Builder(
            builder: (ctx) {
              final roomProv = Provider.of<RoomProvider>(ctx, listen: false);
              final isDuelMode = roomProv.currentRoom?.gameMode == GameMode.DUEL;
              final entryFee = roomProv.currentRoom?.entryFee ?? 0;
              final coinsEarned = _results['coinsEarned'] ?? 0;
              final xpEarned = _results['xpEarned'] ?? 0;
              final hasCoinReward = coinsEarned > 0;
              final hasCoinLoss = isDuelMode && coinsEarned == 0 && entryFee > 0;

              if (!hasCoinReward && !hasCoinLoss && xpEarned <= 0) {
                return const SizedBox.shrink();
              }

              return Padding(
                padding: const EdgeInsets.only(top: 18),
                child: NeoStatRow(
                  backgroundColor: nb.background,
                  items: [
                    if (hasCoinReward)
                      NeoStatItem(
                        label: 'MOEDAS',
                        value: '+$coinsEarned',
                        icon: Icons.monetization_on_rounded,
                        accentColor: AppColors.accentGold,
                      )
                    else if (hasCoinLoss)
                      NeoStatItem(
                        label: 'APOSTA',
                        value: '-$entryFee',
                        icon: Icons.monetization_on_rounded,
                        accentColor: AppColors.accentCoral,
                      ),
                    if (xpEarned > 0)
                      NeoStatItem(
                        label: 'EXPERIÊNCIA',
                        value: '+$xpEarned XP',
                        icon: Icons.star_rounded,
                        accentColor: AppColors.accentSky,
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

  Widget _buildBossResultSection(bool isSmallScreen) {
    final nb = context.nb;
    final victory = _results['victory'] == true;
    final livesRemaining = _results['bossLivesRemaining'] ?? 0;
    final checkpointReverted = _results['checkpointReverted'] == true;
    final newLevel = _results['newCurrentLevel'] ?? 1;

    if (victory) {
      return NeoCard(
        backgroundColor: AppColors.accentMint,
        padding: EdgeInsets.all(isSmallScreen ? 18 : 22),
        child: const Column(
          children: [
            NeoIconTile(
              icon: Icons.military_tech_rounded,
              backgroundColor: AppColors.accentGold,
              size: 52,
              iconSize: 28,
            ),
            SizedBox(height: 10),
            Text(
              'BOSS DERROTADO!',
              style: TextStyle(
                color: AppColors.onBrightInk,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
            SizedBox(height: 4),
            Text(
              'Ganhaste recompensas especiais!',
              style: TextStyle(
                color: AppColors.onBrightInk,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );
    }

    return NeoCard(
      backgroundColor: nb.surface,
      borderColor: AppColors.accentCoral,
      borderWidth: checkpointReverted ? 3 : 2,
      padding: EdgeInsets.all(isSmallScreen ? 18 : 22),
      child: Column(
        children: [
          NeoIconTile(
            icon: checkpointReverted ? Icons.warning_amber_rounded : Icons.heart_broken_rounded,
            backgroundColor: AppColors.accentCoral,
            size: 52,
            iconSize: 28,
          ),
          const SizedBox(height: 10),
          Text(
            checkpointReverted ? 'GAME OVER NO BOSS!' : 'DERROTA!',
            style: const TextStyle(
              color: AppColors.accentCoral,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          if (checkpointReverted)
            Text(
              'Perdeste todas as vidas. Retrocedeste para o Nível $newLevel',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: nb.ink,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            )
          else ...[
            Text(
              'Vidas restantes: $livesRemaining',
              style: TextStyle(
                color: nb.ink,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(3, (index) {
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Icon(
                    index < livesRemaining ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                    color: index < livesRemaining ? AppColors.accentCoral : nb.mutedInk,
                    size: 30,
                  ),
                );
              }),
            ),
          ],
          const SizedBox(height: 16),
          NeoButton(
            label: 'Comprar Vida na Loja',
            icon: Icons.store_rounded,
            variant: NeoButtonVariant.gold,
            onPressed: () => Navigator.pushNamed(context, '/store'),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailedStats(bool isSmallScreen) {
    final nb = context.nb;
    final bestStreak = _results['bestStreak'] ?? 0;
    final totalQuestions = _results['totalQuestions'] ?? 1;
    final correctAnswers = _results['correctAnswers'] ?? 0;
    final wrongAnswers = totalQuestions - correctAnswers;

    return NeoCard(
      backgroundColor: nb.surface,
      padding: EdgeInsets.all(isSmallScreen ? 16 : 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Estatísticas Detalhadas',
            style: TextStyle(
              fontSize: isSmallScreen ? 16 : 18,
              fontWeight: FontWeight.w800,
              color: nb.ink,
            ),
          ),
          const SizedBox(height: 14),
          NeoStatRow(
            backgroundColor: nb.background,
            items: [
              NeoStatItem(
                label: 'ACURÁCIA',
                value: '${_accuracy.toStringAsFixed(1)}%',
                icon: Icons.track_changes_rounded,
                accentColor: AppColors.accentMint,
              ),
              NeoStatItem(
                label: 'SEQUÊNCIA',
                value: '$bestStreak',
                icon: Icons.local_fire_department_rounded,
                accentColor: AppColors.accentGold,
              ),
              NeoStatItem(
                label: 'ERROS',
                value: '$wrongAnswers',
                icon: Icons.close_rounded,
                accentColor: AppColors.accentCoral,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAccuracyChart(bool isSmallScreen) {
    final nb = context.nb;
    return NeoCard(
      backgroundColor: nb.surface,
      padding: EdgeInsets.all(isSmallScreen ? 16 : 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Desempenho',
            style: TextStyle(
              fontSize: isSmallScreen ? 16 : 18,
              fontWeight: FontWeight.w800,
              color: nb.ink,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Text(
                'Acurácia',
                style: TextStyle(
                  fontSize: isSmallScreen ? 13 : 15,
                  color: nb.mutedInk,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Container(
                  height: isSmallScreen ? 12 : 14,
                  decoration: BoxDecoration(
                    color: nb.background,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: nb.border, width: 2),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: (_accuracy / 100).clamp(0.0, 1.0),
                      child: Container(color: _performanceColor),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              NeoPill(
                label: '${_accuracy.toStringAsFixed(1)}%',
                backgroundColor: _performanceColor,
                textColor: AppColors.onBrightInk,
                tabularNumbers: true,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(
    bool isSmallScreen,
    bool isTeamMode,
    bool isSolo,
    bool isDuelMode,
    bool isKahootMode,
  ) {
    final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    final isProgressionMode =
        args?['isSolo'] == true && args?['isPractice'] != true && args?['isSeason'] != true;
    final primaryLabel = _isWaitingRematchResponse
        ? 'Aguardando...'
        : (isProgressionMode ? 'Próximo Nível' : 'Jogar Novamente');

    Future<void> onPrimaryTap() async {
      final auth = Provider.of<AuthProvider>(context, listen: false);
      final roomProv = Provider.of<RoomProvider>(context, listen: false);
      final isHost = roomProv.isPlayerHost(auth.currentUser?.id ?? '');

      if (isDuelMode) {
        setState(() => _isWaitingRematchResponse = true);
        await roomProv.sendRematchRequest(auth.currentUser?.id ?? '');
      } else if (isHost && !isSolo) {
        await roomProv.playAgain(auth.currentUser?.id ?? '');
      } else {
        _navigateBackToLobby();
      }
    }

    void onBackToMenu() {
      final wsProv = Provider.of<WebSocketProvider>(context, listen: false);
      final roomProv = Provider.of<RoomProvider>(context, listen: false);
      wsProv.disconnect();
      roomProv.clearRoom();
      Navigator.pushNamedAndRemoveUntil(context, '/menu', (route) => false);
    }

    if (isSmallScreen) {
      return Column(
        children: [
          NeoButton(
            label: primaryLabel,
            icon: Icons.replay_rounded,
            variant: NeoButtonVariant.primary,
            fullWidth: true,
            height: 52,
            isLoading: _isWaitingRematchResponse,
            onPressed: _isWaitingRematchResponse ? null : onPrimaryTap,
          ),
          if (isTeamMode) ...[
            const SizedBox(height: 12),
            NeoButton(
              label: 'Detalhes das Equipas',
              icon: Icons.groups_rounded,
              variant: NeoButtonVariant.surface,
              fullWidth: true,
              onPressed: () => _showDetailsDialog(context),
            ),
          ],
          if (isKahootMode) ...[
            const SizedBox(height: 12),
            NeoButton(
              label: 'Estatísticas',
              icon: Icons.bar_chart_rounded,
              variant: NeoButtonVariant.surface,
              fullWidth: true,
              onPressed: () => _showKahootStatsDialog(context, isSmallScreen),
            ),
          ],
          const SizedBox(height: 12),
          NeoButton(
            label: 'Voltar ao Menu',
            icon: Icons.home_rounded,
            variant: NeoButtonVariant.surface,
            fullWidth: true,
            onPressed: onBackToMenu,
          ),
        ],
      );
    }

    return Row(
      children: [
        if (isTeamMode) ...[
          Expanded(
            child: NeoButton(
              label: 'Detalhes Equipas',
              icon: Icons.groups_rounded,
              variant: NeoButtonVariant.surface,
              fullWidth: true,
              height: 52,
              onPressed: () => _showDetailsDialog(context),
            ),
          ),
          const SizedBox(width: 14),
        ],
        if (isKahootMode) ...[
          Expanded(
            child: NeoButton(
              label: 'Estatísticas',
              icon: Icons.bar_chart_rounded,
              variant: NeoButtonVariant.surface,
              fullWidth: true,
              height: 52,
              onPressed: () => _showKahootStatsDialog(context, isSmallScreen),
            ),
          ),
          const SizedBox(width: 14),
        ],
        Expanded(
          child: NeoButton(
            label: 'Voltar ao Menu',
            icon: Icons.home_rounded,
            variant: NeoButtonVariant.surface,
            fullWidth: true,
            height: 52,
            onPressed: onBackToMenu,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          flex: 2,
          child: NeoButton(
            label: primaryLabel,
            icon: Icons.replay_rounded,
            variant: NeoButtonVariant.primary,
            fullWidth: true,
            height: 52,
            isLoading: _isWaitingRematchResponse,
            onPressed: _isWaitingRematchResponse ? null : onPrimaryTap,
          ),
        ),
      ],
    );
  }

  void _showDetailsDialog(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => TeamDetailsScreen(leaderboard: _finalLeaderboard),
      ),
    );
  }

  void _showKahootStatsDialog(BuildContext context, bool isSmallScreen) {
    showDialog(
      context: context,
      builder: (ctx) {
        final nb = ctx.nb;
        return Dialog(
          backgroundColor: nb.background,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: nb.border, width: 2),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'As Tuas Estatísticas',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: nb.ink,
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.close_rounded, color: nb.ink),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _buildDetailedStats(isSmallScreen),
                  const SizedBox(height: 14),
                  _buildAccuracyChart(isSmallScreen),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

