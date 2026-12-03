import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/neo_brutal_theme.dart';
import '../../utils/format_utils.dart';
import '../../widgets/neo/neo_widgets.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../services/solo_service.dart';
import '../../providers/core/auth_provider.dart';
import '../../providers/economy/store_provider.dart';
import '../../config/api_config.dart';
import '../../services/api_service.dart';
import '../../services/ad_service.dart';
import '../../widgets/profile/cosmetic_avatar.dart';
import 'package:quizmaster_pro/widgets/core/loading_logo.dart';

class FreeModeResultsScreen extends StatefulWidget {
  const FreeModeResultsScreen({super.key});

  @override
  State<FreeModeResultsScreen> createState() => _FreeModeResultsScreenState();
}

class _FreeModeResultsScreenState extends State<FreeModeResultsScreen> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;
  
  List<dynamic>? _leaderboard;
  bool _isLoadingLeaderboard = true;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _scaleAnimation = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.elasticOut),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeIn),
    );
    _controller.forward();
    
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _fetchLeaderboard();
      final auth = Provider.of<AuthProvider>(context, listen: false);
      auth.refreshUser();
      final isVip = auth.currentUser?.isVip ?? false;
      Provider.of<AdService>(context, listen: false)
          .showInterstitialAfterMatch(isVip: isVip);
    });
  }
  
  Future<void> _fetchLeaderboard() async {
    final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>? ?? {};
    final String gameMode = args['gameMode']?.toString() ?? 'UNKNOWN';
    if (gameMode == 'UNKNOWN') {
      setState(() => _isLoadingLeaderboard = false);
      return;
    }
    
    try {
      final soloService = Provider.of<SoloService>(context, listen: false);
      final lb = await soloService.getFreeModeLeaderboard(gameMode);
      if (mounted) {
        setState(() {
          _leaderboard = lb.take(5).toList();
          _isLoadingLeaderboard = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingLeaderboard = false);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _buildAccuracyChart(bool isSmallScreen, double accuracy) {
    final nb = context.nb;
    final Color performanceColor;
    if (accuracy >= 80) {
      performanceColor = AppColors.accentMint;
    } else if (accuracy >= 50) {
      performanceColor = AppColors.accentGold;
    } else {
      performanceColor = AppColors.accentCoral;
    }

    return NeoCard(
      backgroundColor: nb.surface,
      padding: EdgeInsets.all(isSmallScreen ? 16 : 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Desempenho Geral',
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
                      widthFactor: (accuracy / 100).clamp(0.0, 1.0),
                      child: Container(color: performanceColor),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              NeoPill(
                label: '${accuracy.toStringAsFixed(1)}%',
                backgroundColor: performanceColor,
                textColor: AppColors.onBrightInk,
                tabularNumbers: true,
              ),
            ],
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
    String title,
  ) {
    final nb = context.nb;
    return NeoCard(
      backgroundColor: nb.surface,
      padding: EdgeInsets.all(isSmallScreen ? 14 : 16),
      child: Row(
        children: [
          NeoIconTile(
            icon: icon,
            backgroundColor: color,
            size: 40,
            iconSize: 22,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: nb.mutedInk,
                    fontSize: isSmallScreen ? 11 : 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  text,
                  style: TextStyle(
                    color: nb.ink,
                    fontSize: isSmallScreen ? 16 : 18,
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>? ?? {};
    final String gameMode = args['gameMode']?.toString() ?? 'UNKNOWN';
    final int score = args['score'] as int? ?? 0;
    final int streak = args['streak'] as int? ?? 0;
    final int correctAnswers = args['correctAnswers'] as int? ?? 0;
    final int totalAnswers = args['totalAnswers'] as int? ?? 0;
    final String reason = args['reason']?.toString() ?? 'Fim de Jogo!';
    final String? nextPlayerName = args['nextPlayerName'] as String?;
    final int? nextPlayerScore = args['nextPlayerScore'] as int?;
    final int coinsEarned = args['coinsEarned'] as int? ?? 0;
    final int xpGained = args['xpGained'] as int? ?? 0;

    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 600;
    final double accuracy = totalAnswers > 0 ? (correctAnswers / totalAnswers) * 100 : 0.0;

    return NeoScaffold(
      body: SafeArea(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: isSmallScreen ? 16.0 : 32.0,
              vertical: 20.0,
            ),
            child: Column(
              children: [
                ScaleTransition(
                  scale: _scaleAnimation,
                  child: _buildSoloBanner(isSmallScreen, accuracy, reason, gameMode),
                ),
                SizedBox(height: isSmallScreen ? 18 : 24),
                ScaleTransition(
                  scale: _scaleAnimation,
                  child: NeoCard(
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
                                color: AppColors.accentMint,
                                fontFeatures: const [FontFeature.tabularFigures()],
                              ),
                            ),
                            Text(
                              '/$totalAnswers',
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
                        const SizedBox(height: 16),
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
                                '$score Pts',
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
                      ],
                    ),
                  ),
                ),
                SizedBox(height: isSmallScreen ? 16 : 22),
                _buildAccuracyChart(isSmallScreen, accuracy),
                SizedBox(height: isSmallScreen ? 16 : 22),
                if (gameMode == 'SURVIVAL')
                  _simpleInfoCard(
                    '$streak',
                    Icons.local_fire_department_rounded,
                    AppColors.accentGold,
                    isSmallScreen,
                    'Maior Sequência',
                  ),
                if (coinsEarned > 0 || xpGained > 0) ...[
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _simpleInfoCard(
                          '+$coinsEarned',
                          Icons.monetization_on_rounded,
                          AppColors.accentGold,
                          isSmallScreen,
                          'Moedas Ganhas',
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: _simpleInfoCard(
                          '+$xpGained',
                          Icons.star_rounded,
                          AppColors.accentSky,
                          isSmallScreen,
                          'XP Ganho',
                        ),
                      ),
                    ],
                  ),
                ],
                if (nextPlayerName != null && nextPlayerScore != null) ...[
                  const SizedBox(height: 16),
                  NeoCard(
                    backgroundColor: nb.heroBg,
                    borderColor: AppColors.accentPink,
                    padding: EdgeInsets.all(isSmallScreen ? 16 : 20),
                    child: Column(
                      children: [
                        const NeoIconTile(
                          icon: Icons.leaderboard_rounded,
                          backgroundColor: AppColors.accentPink,
                          iconColor: Colors.white,
                          size: 44,
                          iconSize: 22,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Alvo a Abater!',
                          style: TextStyle(
                            color: nb.ink,
                            fontSize: isSmallScreen ? 15 : 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        RichText(
                          textAlign: TextAlign.center,
                          text: TextSpan(
                            style: TextStyle(
                              fontSize: isSmallScreen ? 14 : 16,
                              color: nb.mutedInk,
                              height: 1.4,
                            ),
                            children: [
                              const TextSpan(text: 'Jogue mais para superar '),
                              TextSpan(
                                text: FormatUtils.formatPublicUsername(nextPlayerName),
                                style: TextStyle(fontWeight: FontWeight.w800, color: nb.ink),
                              ),
                              const TextSpan(text: ', que está logo acima com '),
                              TextSpan(
                                text: '$nextPlayerScore pts',
                                style: TextStyle(fontWeight: FontWeight.w800, color: nb.ink),
                              ),
                              const TextSpan(text: '!'),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                NeoCard(
                  backgroundColor: nb.surface,
                  padding: EdgeInsets.all(isSmallScreen ? 16 : 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const NeoIconTile(
                            icon: Icons.emoji_events_rounded,
                            backgroundColor: AppColors.accentGold,
                            size: 36,
                            iconSize: 20,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            'Top 5 - ${gameMode == "SURVIVAL" ? "Sobrevivência" : "Contra o Tempo"}',
                            style: TextStyle(
                              fontSize: isSmallScreen ? 15 : 17,
                              fontWeight: FontWeight.w800,
                              color: nb.ink,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      if (_isLoadingLeaderboard)
                        const Center(child: LoadingLogo(size: 48))
                      else if (_leaderboard == null || _leaderboard!.isEmpty)
                        Text(
                          'Nenhum ranking encontrado',
                          style: TextStyle(color: nb.mutedInk, fontWeight: FontWeight.w600),
                        )
                      else
                        ..._leaderboard!.asMap().entries.map((entry) {
                          final index = entry.key;
                          final item = entry.value;
                          final displayName = FormatUtils.formatPublicUsername(
                            item['username']?.toString() ?? 'Jogador',
                          );
                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            decoration: BoxDecoration(
                              color: nb.background,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: nb.border, width: 1.5),
                            ),
                            child: Row(
                              children: [
                                NeoPill(
                                  label: '#${index + 1}',
                                  backgroundColor: index == 0 ? AppColors.accentGold : nb.surface,
                                  textColor: index == 0 ? AppColors.onBrightInk : nb.ink,
                                  tabularNumbers: true,
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    displayName,
                                    style: TextStyle(
                                      color: nb.ink,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                Text(
                                  '${item['score']} pts',
                                  style: TextStyle(
                                    color: nb.ink,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 14,
                                    fontFeatures: const [FontFeature.tabularFigures()],
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                    ],
                  ),
                ),
                SizedBox(height: isSmallScreen ? 22 : 30),
                if (isSmallScreen)
                  Column(
                    children: [
                      NeoButton(
                        label: 'Jogar Novamente',
                        icon: Icons.replay_rounded,
                        variant: NeoButtonVariant.primary,
                        fullWidth: true,
                        height: 52,
                        onPressed: () {
                          Navigator.pushReplacementNamed(
                            context,
                            '/quiz-countdown',
                            arguments: {'gameMode': gameMode},
                          );
                        },
                      ),
                      const SizedBox(height: 12),
                      NeoButton(
                        label: 'Voltar ao Menu',
                        icon: Icons.home_rounded,
                        variant: NeoButtonVariant.surface,
                        fullWidth: true,
                        height: 48,
                        onPressed: () {
                          Navigator.of(context).pushNamedAndRemoveUntil('/menu', (route) => false);
                        },
                      ),
                    ],
                  )
                else
                  Row(
                    children: [
                      Expanded(
                        child: NeoButton(
                          label: 'Voltar ao Menu',
                          icon: Icons.home_rounded,
                          variant: NeoButtonVariant.surface,
                          fullWidth: true,
                          height: 52,
                          onPressed: () {
                            Navigator.of(context).pushNamedAndRemoveUntil('/menu', (route) => false);
                          },
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        flex: 2,
                        child: NeoButton(
                          label: 'Jogar Novamente',
                          icon: Icons.replay_rounded,
                          variant: NeoButtonVariant.primary,
                          fullWidth: true,
                          height: 52,
                          onPressed: () {
                            Navigator.pushReplacementNamed(
                              context,
                              '/quiz-countdown',
                              arguments: {'gameMode': gameMode},
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSoloBanner(
    bool isSmallScreen,
    double accuracy,
    String reason,
    String gameMode,
  ) {
    final nb = context.nb;
    final authProvider = context.watch<AuthProvider>();
    final user = authProvider.currentUser;
    if (user == null) return const SizedBox.shrink();

    final storeProvider = context.watch<StoreProvider>();
    final bannerUrl = storeProvider.getBannerUrl(user.activeBannerId);
    final resolvedBanner = ApiConfig.resolveAssetUrl(bannerUrl);
    final primaryInk = resolvedBanner != null ? Colors.white : nb.ink;
    final secondaryInk = resolvedBanner != null ? Colors.white70 : nb.mutedInk;

    final Color performanceColor;
    if (accuracy >= 80) {
      performanceColor = AppColors.accentMint;
    } else if (accuracy >= 50) {
      performanceColor = AppColors.accentGold;
    } else {
      performanceColor = AppColors.accentCoral;
    }

    final displayName = FormatUtils.formatPublicUsername(user.username);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: nb.heroBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: performanceColor, width: 2.5),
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
            SizedBox(
              width: double.infinity,
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: isSmallScreen ? 26 : 36, horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    NeoIconTile(
                      icon: accuracy >= 80
                          ? Icons.emoji_events_rounded
                          : accuracy >= 50
                              ? Icons.star_rounded
                              : Icons.flag_rounded,
                      backgroundColor: performanceColor,
                      size: 44,
                      iconSize: 22,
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
                    Text(
                      displayName,
                      style: TextStyle(
                        fontSize: isSmallScreen ? 22 : 28,
                        fontWeight: FontWeight.w800,
                        color: primaryInk,
                      ),
                    ),
                    const SizedBox(height: 8),
                    NeoPill(
                      label: reason.toUpperCase(),
                      backgroundColor: performanceColor,
                      textColor: AppColors.onBrightInk,
                      fontSize: isSmallScreen ? 13 : 15,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'MODO ${gameMode == "SURVIVAL" ? "SOBREVIVÊNCIA" : "CONTRA O TEMPO"}',
                      style: TextStyle(
                        color: secondaryInk,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                      ),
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

