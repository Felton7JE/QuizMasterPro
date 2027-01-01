import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../widgets/core/app_bottom_nav_bar.dart';
import 'package:provider/provider.dart';
import '../../providers/core/auth_provider.dart';
import '../../providers/economy/season_provider.dart';
import '../../providers/game/room_provider.dart';
import '../../models/room_model.dart';
import '../../models/season_models.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../services/api_service.dart';
import '../../services/asset_manager_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/neo_brutal_theme.dart';
import '../../widgets/core/local_asset_image.dart';
import '../../widgets/neo/neo_widgets.dart';
import '../../utils/snackbar_utils.dart';
import 'package:quizmaster_pro/widgets/core/loading_logo.dart';

class SeasonMapScreen extends StatefulWidget {
  const SeasonMapScreen({super.key});

  @override
  State<SeasonMapScreen> createState() => _SeasonMapScreenState();
}

class _SeasonMapScreenState extends State<SeasonMapScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  bool _isStartingGame = false;
  bool _needsResourceDownload = false;
  bool _isCheckingResources = false;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final auth = context.read<AuthProvider>();
      final prov = context.read<SeasonProvider>();
      if (auth.currentUser != null) {
        if (prov.seasonData == null) {
          await prov.fetchSeasonProgress(auth.currentUser!.id);
        }
        _checkIfResourcesNeedDownload();
      }
    });
  }

  Difficulty _getDifficultyForLevel(int levelNumber, bool isBoss) {
    if (isBoss) return Difficulty.HARD;
    if (levelNumber <= 10) return Difficulty.EASY;
    if (levelNumber <= 20) return Difficulty.MEDIUM;
    return Difficulty.HARD;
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
      addResolved(season.lockedNodeIconUrl);
      addResolved(season.currentNodeIconUrl);
      addResolved(season.completedNodeIconUrl);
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
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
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
                    'Recursos da Temporada',
                    style: TextStyle(
                      color: AppColors.onBrightInk,
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                  Text(
                    'Baixe o plano de fundo e ícones do mapa.',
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
    _animController.dispose();
    super.dispose();
  }

  Future<void> _startSeasonGame(
      int levelNumber, SeasonResponse data, bool isBoss) async {
    if (data.exclusiveCategoryId == null) return;
    if (_isStartingGame) return;

    setState(() => _isStartingGame = true);

    final auth = context.read<AuthProvider>();
    final roomProv = context.read<RoomProvider>();
    final userId = auth.currentUser?.id;

    if (userId == null) {
      setState(() => _isStartingGame = false);
      return;
    }

    // Criar sala para a temporada
    final created = await roomProv.createRoom(
      roomName: 'Temporada Lvl $levelNumber',
      gameMode: GameMode.CLASSIC,
      difficulty: _getDifficultyForLevel(levelNumber, isBoss),
      maxPlayers: 1,
      questionTime: 15,
      questionCount: 10,
      categoryIds: [data.exclusiveCategoryId!],
      assignmentType: 'CHOOSE',
      categoryAssignmentMode: 'AUTO',
      allowSpectators: false,
      enableChat: false,
      showRealTimeRanking: false,
      allowReconnection: false,
      hostId: int.parse(userId),
    );

    if (!created) {
      if (mounted) {
        AppSnackBar.showError(context, 'Erro ao iniciar fase da temporada.');
        setState(() => _isStartingGame = false);
      }
      return;
    }

    await roomProv.setPlayerReady(userId);
    final started = await roomProv.startGame(userId);

    if (!started) {
      if (mounted) {
        setState(() => _isStartingGame = false);
      }
      return;
    }

    final gameId =
        roomProv.lastStartedGameId?.toString() ?? await roomProv.getGameId();

    if (!mounted) return;

    if (gameId != null) {
      setState(() => _isStartingGame = false);
      Navigator.pushReplacementNamed(
        context,
        '/quiz-countdown',
        arguments: {
          'gameId': gameId,
          'playerCategory': '', // Empty string to avoid category leak and backend 0 questions issue
          'isSolo': true,
          'isSeason': true, // Usaremos isto para dar pontos extra no final!
          'levelNumber': levelNumber,
        },
      );
    } else {
      setState(() => _isStartingGame = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    final seasonProv = context.watch<SeasonProvider>();
    final data = seasonProv.seasonData;

    return Scaffold(
      backgroundColor: nb.background,
      bottomNavigationBar: const AppBottomNavBar(),
      extendBodyBehindAppBar: true,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(64),
        child: Container(
          decoration: BoxDecoration(
            color: nb.surface.withValues(alpha: 0.94),
            border: Border(bottom: BorderSide(color: nb.border, width: 2)),
          ),
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  Builder(
                    builder: (context) {
                      void goToMenu() => Navigator.pushNamedAndRemoveUntil(
                            context,
                            '/menu',
                            (route) => false,
                          );
                      return Semantics(
                        button: true,
                        label: 'Voltar ao menu',
                        onTap: goToMenu,
                        child: Tooltip(
                          message: 'Voltar ao menu',
                          child: ExcludeSemantics(
                            child: InkWell(
                              onTap: goToMenu,
                          borderRadius: BorderRadius.circular(11),
                          child: Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: nb.background,
                              borderRadius: BorderRadius.circular(11),
                              border: Border.all(color: nb.border, width: 2),
                              boxShadow: nb.pillShadow(),
                            ),
                            child: Icon(Icons.arrow_back_rounded,
                                color: nb.ink, size: 20),
                          ),
                        ),
                      ),
                    ),
                      );
                    },
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Jornada da Temporada',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 17,
                        color: nb.ink,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (data != null) ...[
                    const SizedBox(width: 6),
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: MediaQuery.of(context).size.width * 0.52,
                      ),
                      child: Wrap(
                        alignment: WrapAlignment.end,
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          NeoPill(
                            label: 'Lvl ${data.currentLevel}',
                            icon: Icons.star_rounded,
                            backgroundColor: AppColors.accentGold,
                            textColor: AppColors.onBrightInk,
                            iconColor: AppColors.onBrightInk,
                            tabularNumbers: true,
                          ),
                          NeoPill(
                            label: '${data.seasonPoints} PTs',
                            icon: Icons.bolt_rounded,
                            backgroundColor: AppColors.accentSky,
                            textColor: AppColors.onBrightInk,
                            iconColor: AppColors.onBrightInk,
                            tabularNumbers: true,
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
      body: seasonProv.isLoading
          ? const Center(child: LoadingLogo(size: 56))
          : seasonProv.error != null
              ? Center(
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
                            'Erro ao carregar mapa: ${seasonProv.error}',
                            style: TextStyle(color: nb.ink, fontWeight: FontWeight.w700),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          NeoButton(
                            label: 'Tentar Novamente',
                            icon: Icons.refresh_rounded,
                            onPressed: () {
                              final auth = context.read<AuthProvider>();
                              if (auth.currentUser != null) {
                                context
                                    .read<SeasonProvider>()
                                    .fetchSeasonProgress(auth.currentUser!.id);
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              : data == null
                  ? Center(
                      child: NeoCard(
                        backgroundColor: nb.surface,
                        child: Text(
                          'Nenhuma temporada ativa.',
                          style: TextStyle(color: nb.mutedInk, fontWeight: FontWeight.w700),
                        ),
                      ),
                    )
                  : _buildMapPath(context, data),
    );
  }

  Widget _buildMapPath(BuildContext context, SeasonResponse data) {
    final nb = context.nb;
    const int totalLevels = 30;
    final String? bgUrl = ApiService.resolveImageUrl(data.mapBackgroundUrl);
    final Map<String, String>? authHeaders =
        ApiService.token != null ? {'Authorization': 'Bearer ${ApiService.token}'} : null;

    final assetManager = context.read<AssetManagerService>();
    final bgPath = bgUrl != null ? assetManager.getLocalPathSync(bgUrl) : null;
    final topPadding = MediaQuery.of(context).padding.top + kToolbarHeight + 8;

    return Stack(
      children: [
        if (bgUrl != null)
          Positioned.fill(
            child: bgPath != null
                ? Image.file(
                    File(bgPath),
                    fit: BoxFit.cover,
                    alignment: Alignment.bottomCenter,
                    color: Colors.black.withValues(alpha: 0.35),
                    colorBlendMode: BlendMode.darken,
                  )
                : CachedNetworkImage(
                    imageUrl: bgUrl,
                    httpHeaders: authHeaders,
                    fit: BoxFit.cover,
                    alignment: Alignment.bottomCenter,
                    color: Colors.black.withValues(alpha: 0.35),
                    colorBlendMode: BlendMode.darken,
                    placeholder: (context, url) => Container(color: nb.background),
                  ),
          ),
        SingleChildScrollView(
          reverse: true,
          physics: const BouncingScrollPhysics(),
          child: Container(
            padding: const EdgeInsets.only(top: 100, bottom: 40, left: 20, right: 20),
            child: Center(
              child: Column(
                children: List.generate(totalLevels, (index) {
                  final levelNumber = totalLevels - index;
                  final isCompleted = levelNumber < data.currentLevel;
                  final isCurrent = levelNumber == data.currentLevel;
                  final isLocked = levelNumber > data.currentLevel;
                  final double offset = math.sin((levelNumber * 0.8)) * 90;

                  return SizedBox(
                    width: double.infinity,
                    child: Column(
                      children: [
                        Transform.translate(
                          offset: Offset(offset, 0),
                          child: _buildLevelNode(
                            context,
                            levelNumber,
                            isCompleted,
                            isCurrent,
                            isLocked,
                            data,
                          ),
                        ),
                        if (index < totalLevels - 1)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            child: Transform.translate(
                              offset: Offset(offset * 0.5, 0),
                              child: Container(
                                width: 6,
                                height: 24,
                                decoration: BoxDecoration(
                                  color: isCompleted ? AppColors.accentGold : nb.surface,
                                  borderRadius: BorderRadius.circular(3),
                                  border: Border.all(color: nb.border, width: 1.5),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                }),
              ),
            ),
          ),
        ),
        Positioned(
          top: topPadding,
          left: 0,
          right: 0,
          child: _buildDownloadBanner(),
        ),
        if (_isStartingGame)
          Positioned.fill(
            child: Container(
              color: Colors.black54,
              child: const Center(child: LoadingLogo(size: 56)),
            ),
          ),
      ],
    );
  }

  Widget _buildLevelNode(
    BuildContext context,
    int levelNumber,
    bool isCompleted,
    bool isCurrent,
    bool isLocked,
    SeasonResponse data,
  ) {
    final nb = context.nb;
    SeasonReward? reward;
    for (final r in data.rewards) {
      if (r.levelRequired == levelNumber) {
        reward = r;
        break;
      }
    }

    final isBoss = (reward?.isBossLevel ?? false) ||
        (reward?.bossImageUrl != null) ||
        (levelNumber % 5 == 0);
    final bossImageUrl = ApiService.resolveImageUrl(reward?.bossImageUrl);
    final bossName = reward?.bossName;

    final lockedIconUrl = ApiService.resolveImageUrl(data.lockedNodeIconUrl);
    final currentIconUrl = ApiService.resolveImageUrl(data.currentNodeIconUrl);
    final completedIconUrl = ApiService.resolveImageUrl(data.completedNodeIconUrl);

    final Color nodeFill = isBoss
        ? (isCurrent
            ? AppColors.accentCoral
            : isCompleted
                ? AppColors.accentGold
                : nb.surfaceAlt)
        : isCompleted
            ? AppColors.accentMint
            : isCurrent
                ? AppColors.accentSky
                : nb.surfaceAlt;

    final phaseTitle =
        isBoss && bossName != null ? bossName : 'Fase $levelNumber';
    final phaseStatus = isLocked
        ? 'bloqueada'
        : isCurrent
            ? (isBoss ? 'batalha atual' : 'fase atual')
            : 'concluída';

    void handleNodeTap() {
      if (isLocked) {
        AppSnackBar.showError(
          context,
          'Fase bloqueada! Passe de nível na temporada para abrir.',
        );
      } else {
        _showSeasonLevelDetailsModal(
          levelNumber: levelNumber,
          data: data,
          isBoss: isBoss,
          bossName: bossName,
          bossImageUrl: bossImageUrl,
          reward: reward,
          isCompleted: isCompleted,
        );
      }
    }

    return Semantics(
      button: true,
      label: '${isBoss ? 'Chefe, ' : ''}$phaseTitle, $phaseStatus',
      onTap: handleNodeTap,
      child: ExcludeSemantics(
        child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: handleNodeTap,
      child: AnimatedBuilder(
        animation: _animController,
        builder: (context, child) {
          final scale = isCurrent ? 1.0 + (_animController.value * 0.08) : 1.0;

          return Transform.scale(
            scale: scale,
            child: Column(
              children: [
                Stack(
                  alignment: Alignment.center,
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: isBoss ? 80 : 66,
                      height: isBoss ? 80 : 66,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: nodeFill,
                        border: Border.all(
                          color: nb.border,
                          width: isCurrent ? 3 : 2,
                        ),
                        boxShadow: isCurrent ? nb.cardShadow() : const [],
                      ),
                      child: ClipOval(
                        child: _buildNodeContent(
                          isBoss: isBoss,
                          bossImageUrl: bossImageUrl,
                          levelNumber: levelNumber,
                          isLocked: isLocked,
                          isCurrent: isCurrent,
                          isCompleted: isCompleted,
                          lockedIconUrl: lockedIconUrl,
                          currentIconUrl: currentIconUrl,
                          completedIconUrl: completedIconUrl,
                        ),
                      ),
                    ),
                    if (isBoss)
                      Positioned(
                        top: -10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: isCurrent
                                ? AppColors.accentCoral
                                : isCompleted
                                    ? AppColors.accentGold
                                    : nb.surface,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: nb.border, width: 1.5),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                isCompleted
                                    ? Icons.workspace_premium_rounded
                                    : Icons.local_fire_department_rounded,
                                color: (isCurrent || isCompleted)
                                    ? AppColors.onBrightInk
                                    : nb.mutedInk,
                                size: 12,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                isCompleted ? 'DERROTADO' : 'BOSS',
                                style: TextStyle(
                                  color: (isCurrent || isCompleted)
                                      ? AppColors.onBrightInk
                                      : nb.mutedInk,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 9,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: nb.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isCurrent
                          ? (isBoss ? AppColors.accentCoral : AppColors.accentSky)
                          : nb.border,
                      width: isCurrent ? 2 : 1.5,
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        isBoss && bossName != null ? bossName : 'Fase $levelNumber',
                        style: TextStyle(
                          color: isLocked ? nb.mutedInk : nb.ink,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        isLocked
                            ? 'Bloqueado'
                            : isCurrent
                                ? (isBoss ? 'Batalhar!' : 'Jogar!')
                                : 'Concluído',
                        style: TextStyle(
                          color: isLocked
                              ? nb.mutedInk
                              : isCurrent
                                  ? (isBoss ? AppColors.accentCoral : AppColors.accentPink)
                                  : AppColors.accentMint,
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
        ),
      ),
    );
  }

  Widget _buildNodeContent({
    required bool isBoss,
    required String? bossImageUrl,
    required int levelNumber,
    required bool isLocked,
    required bool isCurrent,
    required bool isCompleted,
    required String? lockedIconUrl,
    required String? currentIconUrl,
    required String? completedIconUrl,
  }) {
    final nb = context.nb;
    if (isBoss) {
      if (bossImageUrl != null && bossImageUrl.isNotEmpty) {
        return Stack(
          alignment: Alignment.center,
          children: [
            isLocked
                ? ColorFiltered(
                    colorFilter: const ColorFilter.mode(Colors.black54, BlendMode.darken),
                    child: SizedBox(
                      width: 80,
                      height: 80,
                      child: LocalAssetImage(imageUrl: bossImageUrl, fit: BoxFit.cover),
                    ),
                  )
                : SizedBox(
                    width: 80,
                    height: 80,
                    child: LocalAssetImage(imageUrl: bossImageUrl, fit: BoxFit.cover),
                  ),
            if (isLocked)
              lockedIconUrl != null
                  ? SizedBox(
                      width: 32,
                      height: 32,
                      child: LocalAssetImage(imageUrl: lockedIconUrl, fit: BoxFit.cover),
                    )
                  : const Icon(Icons.lock_rounded, color: Colors.white70, size: 28),
            if (isCompleted)
              Positioned(
                bottom: 4,
                right: 4,
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: const BoxDecoration(color: Colors.black87, shape: BoxShape.circle),
                  child: const Icon(Icons.check_circle_rounded, color: AppColors.accentMint, size: 18),
                ),
              ),
          ],
        );
      }
      return Center(
        child: Icon(
          isLocked ? Icons.lock_rounded : Icons.shield_rounded,
          color: isLocked ? nb.mutedInk : AppColors.onBrightInk,
          size: 32,
        ),
      );
    }

    if (isLocked) {
      if (lockedIconUrl != null && lockedIconUrl.isNotEmpty) {
        return Center(
          child: SizedBox(
            width: 42,
            height: 42,
            child: LocalAssetImage(imageUrl: lockedIconUrl, fit: BoxFit.cover),
          ),
        );
      }
      return Center(
        child: Icon(Icons.lock_rounded, color: nb.mutedInk, size: 26),
      );
    }

    if (isCompleted) {
      if (completedIconUrl != null && completedIconUrl.isNotEmpty) {
        return Center(
          child: SizedBox(
            width: 42,
            height: 42,
            child: LocalAssetImage(imageUrl: completedIconUrl, fit: BoxFit.cover),
          ),
        );
      }
      return const Center(
        child: Icon(Icons.check_circle_rounded, color: AppColors.onBrightInk, size: 30),
      );
    }

    if (currentIconUrl != null && currentIconUrl.isNotEmpty) {
      return Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: 46,
            height: 46,
            child: LocalAssetImage(imageUrl: currentIconUrl, fit: BoxFit.cover),
          ),
          Text(
            '$levelNumber',
            style: const TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 20,
              color: Colors.white,
              shadows: [Shadow(color: Colors.black, blurRadius: 6, offset: Offset(0, 2))],
            ),
          ),
        ],
      );
    }

    return Center(
      child: Text(
        '$levelNumber',
        style: const TextStyle(
          fontWeight: FontWeight.w800,
          fontSize: 20,
          color: AppColors.onBrightInk,
          fontFeatures: [FontFeature.tabularFigures()],
        ),
      ),
    );
  }

  void _showSeasonLevelDetailsModal({
    required int levelNumber,
    required SeasonResponse data,
    required bool isBoss,
    required String? bossName,
    required String? bossImageUrl,
    required SeasonReward? reward,
    required bool isCompleted,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final nb = ctx.nb;
        return Container(
          decoration: BoxDecoration(
            color: nb.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border(
              top: BorderSide(color: nb.border, width: 2.5),
              left: BorderSide(color: nb.border, width: 2.5),
              right: BorderSide(color: nb.border, width: 2.5),
            ),
          ),
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: nb.divider,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    if (isBoss && bossImageUrl != null && bossImageUrl.isNotEmpty)
                      Container(
                        width: 58,
                        height: 58,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.accentCoral, width: 2.5),
                        ),
                        child: ClipOval(
                          child: LocalAssetImage(imageUrl: bossImageUrl, fit: BoxFit.cover),
                        ),
                      )
                    else
                      NeoIconTile(
                        icon: isBoss
                            ? Icons.shield_rounded
                            : (isCompleted
                                ? Icons.check_circle_rounded
                                : Icons.sports_esports_rounded),
                        backgroundColor:
                            isBoss ? AppColors.accentCoral : AppColors.accentSky,
                        size: 54,
                        iconSize: 28,
                      ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isBoss
                                ? 'Fase $levelNumber · ${bossName ?? "Chefão"}'
                                : 'Fase $levelNumber · ${data.name}',
                            style: TextStyle(
                              color: nb.ink,
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              NeoPill(
                                label: isBoss
                                    ? 'CHEFÃO'
                                    : (isCompleted ? 'CONCLUÍDO' : 'EM ANDAMENTO'),
                                backgroundColor: isBoss
                                    ? AppColors.accentCoral
                                    : (isCompleted ? AppColors.accentMint : AppColors.accentSky),
                                textColor: AppColors.onBrightInk,
                                fontSize: 11,
                              ),
                              Text(
                                '10 Perguntas · 15s',
                                style: TextStyle(
                                  color: nb.mutedInk,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                NeoCard(
                  backgroundColor: nb.background,
                  borderColor: isBoss ? AppColors.accentCoral : nb.border,
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      if (isBoss && bossImageUrl != null && bossImageUrl.isNotEmpty)
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: nb.border, width: 1.5),
                          ),
                          child: ClipOval(
                            child: CachedNetworkImage(
                              imageUrl: bossImageUrl,
                              httpHeaders: ApiService.token != null
                                  ? {'Authorization': 'Bearer ${ApiService.token}'}
                                  : null,
                              fit: BoxFit.cover,
                              placeholder: (_, __) => const SizedBox.shrink(),
                              errorWidget: (_, __, ___) => const Icon(
                                Icons.shield_rounded,
                                color: AppColors.accentCoral,
                              ),
                            ),
                          ),
                        )
                      else
                        NeoIconTile(
                          icon: isBoss ? Icons.shield_rounded : Icons.smart_toy_rounded,
                          backgroundColor: isBoss ? AppColors.accentCoral : AppColors.accentSky,
                          size: 42,
                          iconSize: 22,
                        ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isBoss
                                  ? (bossName ?? 'Chefão da Temporada')
                                  : 'Bot Competitivo da Temporada',
                              style: TextStyle(
                                color: nb.ink,
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                              ),
                            ),
                            Text(
                              isBoss
                                  ? 'Boss de Capítulo (Desafio Máximo!)'
                                  : 'Duelo 1v1 valendo pontos no Passe',
                              style: TextStyle(
                                color: isBoss ? AppColors.accentCoral : nb.mutedInk,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (isBoss)
                        Row(
                          children: List.generate(3, (idx) {
                            return const Padding(
                              padding: EdgeInsets.only(left: 2),
                              child: Icon(
                                Icons.favorite_rounded,
                                size: 18,
                                color: AppColors.accentCoral,
                              ),
                            );
                          }),
                        ),
                    ],
                  ),
                ),
                if (reward != null &&
                    (reward.freeRewardType != 'NONE' ||
                        (reward.premiumRewardType != null &&
                            reward.premiumRewardType != 'NONE'))) ...[
                  const SizedBox(height: 12),
                  NeoCard(
                    backgroundColor: nb.background,
                    borderColor: AppColors.accentGold,
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        const NeoIconTile(
                          icon: Icons.card_giftcard_rounded,
                          backgroundColor: AppColors.accentGold,
                          size: 38,
                          iconSize: 20,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Prêmio ao passar este Nível:',
                                style: TextStyle(
                                  color: nb.mutedInk,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                reward.premiumRewardValue ??
                                    reward.freeRewardValue ??
                                    'Recompensas do Passe',
                                style: TextStyle(
                                  color: nb.ink,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                NeoButton(
                  label: isBoss
                      ? 'DESAFIAR BOSS'
                      : (isCompleted ? 'JOGAR NOVAMENTE' : 'INICIAR DUELO'),
                  icon: isBoss ? Icons.flash_on_rounded : Icons.play_arrow_rounded,
                  variant: isBoss ? NeoButtonVariant.danger : NeoButtonVariant.mint,
                  fullWidth: true,
                  height: 52,
                  fontSize: 15,
                  onPressed: () {
                    Navigator.pop(ctx);
                    _startSeasonGame(levelNumber, data, isBoss);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
