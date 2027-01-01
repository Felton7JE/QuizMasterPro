import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/core/auth_provider.dart';
import '../../providers/solo/solo_provider.dart';
import '../../services/solo_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/neo_brutal_theme.dart';
import '../../utils/snackbar_utils.dart';
import '../../widgets/economy/energy_recharge_modal.dart';
import '../../widgets/neo/neo_widgets.dart';
import 'package:quizmaster_pro/widgets/core/loading_logo.dart';

class SoloMapScreen extends StatefulWidget {
  const SoloMapScreen({super.key});

  @override
  State<SoloMapScreen> createState() => _SoloMapScreenState();
}

class _SoloMapScreenState extends State<SoloMapScreen> with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  final ScrollController _scrollController = ScrollController();

  /// Altura fixa por nó — garante espaçamento 100% uniforme em todos os chunks
  static const double _nodeHeight = 110.0;

  /// Maps category name keywords to boss image asset paths
  static const Map<String, String> _bossImages = {
    'ciencias': 'assets/images/solo/boss_ciencias_v2.png',
    'ciência': 'assets/images/solo/boss_ciencias_v2.png',
    'ciências': 'assets/images/solo/boss_ciencias_v2.png',
    'science': 'assets/images/solo/boss_ciencias_v2.png',
    'geografia': 'assets/images/solo/boss_geografia_v2.png',
    'geography': 'assets/images/solo/boss_geografia_v2.png',
    'historia': 'assets/images/solo/boss_historia_v2.png',
    'história': 'assets/images/solo/boss_historia_v2.png',
    'history': 'assets/images/solo/boss_historia_v2.png',
    'ingles': 'assets/images/solo/boss_ingles_v2.png',
    'inglês': 'assets/images/solo/boss_ingles_v2.png',
    'english': 'assets/images/solo/boss_ingles_v2.png',
    'matematica': 'assets/images/solo/boss_matematica_v2.png',
    'matemática': 'assets/images/solo/boss_matematica_v2.png',
    'math': 'assets/images/solo/boss_matematica_v2.png',
    'portugues': 'assets/images/solo/boss_portugues_v2.png',
    'português': 'assets/images/solo/boss_portugues_v2.png',
    'portuguese': 'assets/images/solo/boss_portugues_v2.png',
  };

  /// Resolve the boss image for a given category
  String? _getBossImage(String? categoryName) {
    if (categoryName == null) return null;
    final lower = categoryName.toLowerCase().trim();
    for (final entry in _bossImages.entries) {
      if (lower.contains(entry.key)) return entry.value;
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final prov = context.read<SoloProvider>();
      if (prov.mapData == null) {
        await prov.fetchMapProgress();
      }
      // Scroll até ao nível atual do jogador após dados carregados
      if (mounted) {
        // Aguarda a renderização completa da scroll view
        Future.delayed(const Duration(milliseconds: 300), () {
          if (mounted) _scrollToCurrentLevel(prov);
        });
      }
    });
  }

  /// Calcula a posição do nível atual e faz scroll até lá.
  /// O mapa tem os níveis mais altos no TOPO, então o nível 1 está no FUNDO.
  /// Cada nó tem altura [_nodeHeight]. O scroll máximo = nível 100 (topo).
  void _scrollToCurrentLevel(SoloProvider prov) {
    if (!_scrollController.hasClients) return;
    final totalLevels = prov.mapData?.levels.length ?? 100;
    final currentLevel = prov.mapData?.currentUnlockedLevel ?? 1;
    final maxExtent = _scrollController.position.maxScrollExtent;

    // Nível 1 está no fundo (maxExtent), nível 100 no topo (0).
    // Calculamos a posição proporcional invertida.
    final levelFromTop = totalLevels - currentLevel; // quantos níveis do topo
    final ratio = levelFromTop / (totalLevels > 1 ? totalLevels - 1 : 1);
    final targetOffset = (maxExtent * ratio).clamp(0.0, maxExtent);

    _scrollController.jumpTo(targetOffset);
  }

  @override
  void dispose() {
    _animController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    final auth = context.watch<AuthProvider>();
    final soloProv = context.watch<SoloProvider>();
    final user = auth.currentUser;

    return Scaffold(
      backgroundColor: nb.background,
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
                      'Jornada Solo',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 17,
                        color: nb.ink,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 6),
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width * 0.56,
                    ),
                    child: Wrap(
                      alignment: WrapAlignment.end,
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        NeoPill(
                          label: '${user?.energy ?? 100}',
                          icon: Icons.bolt_rounded,
                          backgroundColor: AppColors.accentSky,
                          textColor: AppColors.onBrightInk,
                          iconColor: AppColors.onBrightInk,
                          tabularNumbers: true,
                          onTap: () => EnergyRechargeModal.show(context),
                        ),
                        NeoPill(
                          label: '${soloProv.mapData?.totalStars ?? 0}',
                          icon: Icons.star_rounded,
                          backgroundColor: AppColors.accentGold,
                          textColor: AppColors.onBrightInk,
                          iconColor: AppColors.onBrightInk,
                          tabularNumbers: true,
                        ),
                        NeoPill(
                          label: '${user?.coins ?? 0}',
                          icon: Icons.monetization_on_rounded,
                          backgroundColor: AppColors.accentMint,
                          textColor: AppColors.onBrightInk,
                          iconColor: AppColors.onBrightInk,
                          tabularNumbers: true,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: Stack(
        children: [
          if (soloProv.isLoadingMap && soloProv.mapData == null)
            const Center(child: LoadingLogo(size: 56))
          else if (soloProv.error != null && soloProv.mapData == null)
            Center(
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
                        'Erro ao carregar mapa: ${soloProv.error}',
                        style: TextStyle(color: nb.ink, fontWeight: FontWeight.w700),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      NeoButton(
                        label: 'Tentar Novamente',
                        icon: Icons.refresh_rounded,
                        onPressed: () => soloProv.fetchMapProgress(),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else
            Stack(
              children: [
                _buildMapPath(context, soloProv.mapData?.levels ?? []),
                if (soloProv.isLoadingMap)
                  const Positioned(
                    top: kToolbarHeight + 40,
                    left: 0,
                    right: 0,
                    child: Center(child: LoadingLogo(size: 52)),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  String _getBiomeBackgroundForLevel(int startLevel) {
    if (startLevel == 1) return 'assets/images/solo/1.png'; // Início (Base)
    if (startLevel == 91) return 'assets/images/solo/5.png'; // Fim (Topo)
    
    // Tile Repetível no Meio
    if (startLevel <= 31) return 'assets/images/solo/2.png';
    if (startLevel <= 61) return 'assets/images/solo/3.png';
    return 'assets/images/solo/4.png';
  }

  Widget _buildMapPath(BuildContext context, List<SoloLevelDto> levels) {
    if (levels.isEmpty) {
      return const Center(
        child: Text('Sem níveis disponíveis.', style: TextStyle(color: Colors.white)),
      );
    }

    final List<Widget> chunks = [];
    final int totalChunks = (levels.length / 10).ceil();
    
    // Itera do chunk mais alto para o mais baixo (ordem visual no topo da tela)
    for (int i = totalChunks - 1; i >= 0; i--) {
      final startLevel = (i * 10) + 1;
      final String bg = _getBiomeBackgroundForLevel(startLevel);
      final int visualIndex = (totalChunks - 1) - i;
      
      final bool isFirstVisual = visualIndex == 0;
      const double overlap = 80.0;
      // Altura do chunk baseada na altura fixa por nó × 10 níveis
      const double chunkHeight = _nodeHeight * 10 + 80; // 80px extra para o topo do chunk (espaço para o fundo transbordar)
      final double layoutHeight = isFirstVisual ? chunkHeight : chunkHeight - overlap;

      // SOLUÇÃO MESTRA: O Gradiente de Sobreposição no Fundo
      Widget bgWidget = Container(
        width: double.infinity,
        height: chunkHeight,
        decoration: BoxDecoration(
          image: DecorationImage(
            image: AssetImage(bg),
            fit: BoxFit.fill,
          ),
        ),
      );

      if (!isFirstVisual) {
        bgWidget = Align(
          alignment: Alignment.bottomCenter,
          heightFactor: layoutHeight / chunkHeight,
          child: ShaderMask(
            shaderCallback: (Rect bounds) {
              return const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.transparent, Colors.white],
                stops: [0.0, overlap / chunkHeight],
              ).createShader(bounds);
            },
            blendMode: BlendMode.dstIn,
            child: bgWidget,
          ),
        );
      }

      // NODES: altura fixa por nó para espaçamento uniforme em todos os chunks
      Widget nodesWidget = SizedBox(
        height: chunkHeight,
        child: Column(
          children: List.generate(10, (index) {
            final int expectedLevelNumber = startLevel + 9 - index;
            final levelMatch = levels.where((l) => l.levelNumber == expectedLevelNumber).toList();

            if (levelMatch.isEmpty) {
              return const SizedBox(height: _nodeHeight);
            }

            final level = levelMatch.first;
            final isCurrent = level.unlocked && !level.completed;

            Widget nodeContent = _buildLevelNode(context, level, isCurrent);
            if (expectedLevelNumber == 1) {
              nodeContent = Transform.translate(
                offset: const Offset(0, 0),
                child: nodeContent,
              );
            }

            return SizedBox(
              height: _nodeHeight,
              child: Center(
                child: nodeContent,
              ),
            );
          }),
        ),
      );

      chunks.add(
        Stack(
          clipBehavior: Clip.none, // Permite que o fundo transborde para o chunk de cima
          children: [
            bgWidget,
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              height: chunkHeight,
              child: nodesWidget,
            ),
          ],
        )
      );
    }

    // O scroll inicial é feito em initState via _scrollToCurrentLevel()

    return SingleChildScrollView(
      controller: _scrollController,
      physics: const BouncingScrollPhysics(),
      child: Container(
        color: const Color(0xFF030712),
        child: Column(
          children: [
            SizedBox(height: MediaQuery.of(context).padding.top + kToolbarHeight + 40),
            ...chunks,
            const SizedBox(height: 60),
          ],
        ),
      ),
    );
  }


  Widget _buildLevelNode(BuildContext context, SoloLevelDto level, bool isCurrent) {
    final nb = context.nb;
    final isBoss = level.isBossLevel;
    final bossImage = isBoss ? _getBossImage(level.categoryName) : null;
    final statusLabel = !level.unlocked
        ? 'bloqueado'
        : isCurrent
            ? 'atual'
            : level.completed
                ? 'concluído com ${level.starsCount} estrelas'
                : 'desbloqueado';
    final nodeSemanticLabel =
        '${isBoss ? 'Chefe, ' : ''}Nível ${level.levelNumber}, ${level.categoryDisplayName}, $statusLabel';

    void handleNodeTap() {
      if (level.unlocked) {
        _showLevelDetailsModal(context, level);
      } else {
        final totalStars = context.read<SoloProvider>().mapData?.totalStars ?? 0;
        if (level.requiredStarsToUnlock > totalStars) {
          AppSnackBar.showWarning(
            context,
            'Precisas de ${level.requiredStarsToUnlock} estrelas para abrir este capítulo! Tens $totalStars.',
          );
        } else {
          AppSnackBar.showError(
            context,
            'Nível bloqueado! Completa os níveis anteriores.',
          );
        }
      }
    }

    return Semantics(
      button: true,
      label: nodeSemanticLabel,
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
                    if (isBoss && bossImage != null)
                      Container(
                        width: 78,
                        height: 78,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: level.completed
                                ? AppColors.accentMint
                                : isCurrent
                                    ? AppColors.accentCoral
                                    : nb.border,
                            width: isCurrent ? 3 : 2,
                          ),
                          boxShadow: isCurrent ? nb.cardShadow() : const [],
                        ),
                        child: ClipOval(
                          child: level.unlocked
                              ? Image.asset(bossImage, fit: BoxFit.cover)
                              : ColorFiltered(
                                  colorFilter: const ColorFilter.mode(
                                    Colors.grey,
                                    BlendMode.saturation,
                                  ),
                                  child: Image.asset(bossImage, fit: BoxFit.cover),
                                ),
                        ),
                      )
                    else if (!level.unlocked)
                      Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: nb.border, width: 2),
                        ),
                        child: ClipOval(
                          child: Image.asset(
                            'assets/images/solo/icon_cadeado.png',
                            fit: BoxFit.cover,
                          ),
                        ),
                      )
                    else
                      Container(
                        width: 66,
                        height: 66,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: level.completed
                                ? AppColors.accentMint
                                : isCurrent
                                    ? AppColors.accentGold
                                    : nb.border,
                            width: isCurrent ? 3 : 2,
                          ),
                          boxShadow: isCurrent ? nb.cardShadow() : const [],
                        ),
                        child: ClipOval(
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Image.asset(
                                'assets/images/solo/icon_desbloqueado.png',
                                fit: BoxFit.cover,
                                width: 66,
                                height: 66,
                              ),
                              Text(
                                '${level.levelNumber}',
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 22,
                                  color: Colors.white,
                                  shadows: [
                                    Shadow(
                                      color: Colors.black.withValues(alpha: 0.75),
                                      blurRadius: 4,
                                      offset: const Offset(1, 1),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    if (isBoss)
                      Positioned(
                        top: -12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: level.unlocked ? AppColors.accentCoral : nb.surfaceAlt,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: nb.border, width: 1.5),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.warning_amber_rounded,
                                color: level.unlocked ? AppColors.onBrightInk : nb.mutedInk,
                                size: 12,
                              ),
                              const SizedBox(width: 2),
                              Text(
                                'BOSS',
                                style: TextStyle(
                                  color: level.unlocked ? AppColors.onBrightInk : nb.mutedInk,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    if (level.completed && level.starsCount > 0)
                      Positioned(
                        bottom: -8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: nb.surface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: nb.border, width: 1.5),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: List.generate(3, (starIdx) {
                              return Icon(
                                Icons.star_rounded,
                                size: 14,
                                color: starIdx < level.starsCount
                                    ? AppColors.accentGold
                                    : nb.mutedInk.withValues(alpha: 0.35),
                              );
                            }),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: nb.surface.withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: nb.border, width: 1),
                  ),
                  child: Text(
                    level.categoryDisplayName,
                    style: TextStyle(
                      color: level.unlocked ? nb.ink : nb.mutedInk,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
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

  void _showLevelDetailsModal(BuildContext context, SoloLevelDto level) {
    final bossImage = level.isBossLevel ? _getBossImage(level.categoryName) : null;

    try {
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
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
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
                      if (level.isBossLevel && bossImage != null)
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.accentCoral, width: 2.5),
                          ),
                          child: ClipOval(
                            child: Image.asset(bossImage, fit: BoxFit.cover),
                          ),
                        )
                      else
                        NeoIconTile(
                          icon: level.isBossLevel
                              ? Icons.shield_rounded
                              : Icons.sports_esports_rounded,
                          backgroundColor:
                              level.isBossLevel ? AppColors.accentCoral : AppColors.accentGold,
                          size: 54,
                          iconSize: 28,
                        ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Nível ${level.levelNumber} · ${level.categoryDisplayName}',
                              style: TextStyle(
                                color: nb.ink,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Dificuldade: ${level.difficulty}',
                              style: TextStyle(
                                color: nb.mutedInk,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  NeoCard(
                    backgroundColor: nb.background,
                    borderColor: level.isBossLevel ? AppColors.accentCoral : nb.border,
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        if (level.isBossLevel && bossImage != null)
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: nb.border, width: 1.5),
                            ),
                            child: ClipOval(
                              child: Image.asset(bossImage, fit: BoxFit.cover),
                            ),
                          )
                        else
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: AppColors.accentSky,
                              shape: BoxShape.circle,
                              border: Border.all(color: nb.border, width: 1.5),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              (level.bossName != null && level.bossName!.isNotEmpty)
                                  ? level.bossName![0]
                                  : 'B',
                              style: const TextStyle(
                                color: AppColors.onBrightInk,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Oponente: ${level.bossName}',
                                style: TextStyle(
                                  color: nb.ink,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14,
                                ),
                              ),
                              Text(
                                level.isBossLevel
                                    ? 'Boss de Capítulo (Desafio Máximo!)'
                                    : 'Bot Competitivo',
                                style: TextStyle(
                                  color: level.isBossLevel ? AppColors.accentCoral : nb.mutedInk,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (level.isBossLevel)
                          Row(
                            children: List.generate(3, (idx) {
                              return Icon(
                                Icons.favorite_rounded,
                                size: 18,
                                color: idx < level.bossLivesRemaining
                                    ? AppColors.accentCoral
                                    : nb.divider,
                              );
                            }),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  NeoButton(
                    label: level.isBossLevel ? 'DESAFIAR BOSS' : 'INICIAR DUELO',
                    icon: Icons.play_arrow_rounded,
                    variant: level.isBossLevel
                        ? NeoButtonVariant.danger
                        : NeoButtonVariant.mint,
                    fullWidth: true,
                    height: 52,
                    fontSize: 16,
                    onPressed: () {
                      final currentEnergy =
                          context.read<SoloProvider>().mapData?.currentEnergy ?? 0;
                      if (currentEnergy < 1) {
                        Navigator.pop(ctx);
                        EnergyRechargeModal.show(context);
                        return;
                      }
                      Navigator.pop(ctx);
                      if (level.isBossLevel) {
                        Navigator.pushNamed(
                          context,
                          '/quiz-countdown',
                          arguments: {
                            'gameMode': 'BOSS_BATTLE',
                            'level': level,
                          },
                        );
                      } else {
                        Navigator.pushNamed(
                          context,
                          '/quiz-countdown',
                          arguments: {
                            'gameMode': 'SOLO_MAP',
                            'levelNumber': level.levelNumber,
                          },
                        );
                      }
                    },
                  ),
                ],
              ),
            ),
          );
        },
      );
    } catch (e) {
      debugPrint('Error showing level modal: $e');
    }
  }
}
